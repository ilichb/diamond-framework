// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// RESEARCH PROTOTYPE — P-21 age rule on top of the P-12 frontier registry.
// Not production. P-21 is separate from P-12: the diff binds the count; this
// registry ages unchanged leaves and refreshes only on a real leaf change.

import {MerkleDiffFrontier} from "./MerkleDiffFrontier.sol";

contract AgeAwareFrontierRegistry {
    struct FrontierProof {
        bytes32 oldRoot;
        bytes32 newRoot;
        uint256[] indices;
        bytes32[] oldLeaves;
        bytes32[] newLeaves;
        bytes32[] boundary;
    }

    MerkleDiffFrontier public immutable verifier;
    address public immutable sequencer;
    uint256 public immutable maxAge;

    mapping(uint256 => bytes32) public rootOf;
    mapping(uint256 => bytes32) public epochRootOf;
    mapping(uint256 => uint32) public changedEntriesOf;
    mapping(address => bool) public known;
    mapping(address => uint256) public lastChangedEpoch;
    mapping(uint256 => address) public validatorAt;
    uint256 public latestEpoch;
    bool public initialized;

    event Genesis(bytes32 root, bytes32 epochRoot);
    event Transition(
        uint256 indexed epoch,
        bytes32 oldRoot,
        bytes32 newRoot,
        bytes32 epochRoot,
        uint32 changedEntries
    );

    error NotSequencer(address caller);
    error AlreadyInitialized();
    error NotInitialized();
    error ZeroRoot();
    error BadValidators(uint256 length);
    error DuplicateValidator(address validator);
    error ZeroValidator();
    error OldRootMismatch(bytes32 expected, bytes32 got);
    error DiffRejected();
    error TooManyChanges(uint256 count);

    constructor(address verifier_, address sequencer_, uint256 maxAge_) {
        verifier = MerkleDiffFrontier(verifier_);
        sequencer = sequencer_;
        maxAge = maxAge_;
    }

    function digestFor(uint256 epoch, bytes32 root) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(epoch, root));
    }

    /// @notice Genesis: 500 validators in tree-index order (ascending address).
    ///         All leaves start at epoch 0; none has a change record yet.
    function postGenesis(bytes32 root, address[] calldata validators) external {
        if (msg.sender != sequencer) revert NotSequencer(msg.sender);
        if (initialized) revert AlreadyInitialized();
        if (root == bytes32(0)) revert ZeroRoot();
        if (validators.length != 500) revert BadValidators(validators.length);
        for (uint256 i = 0; i < validators.length; ++i) {
            address v = validators[i];
            if (v == address(0)) revert ZeroValidator();
            if (known[v]) revert DuplicateValidator(v);
            known[v] = true;
            validatorAt[i] = v;
            // lastChangedEpoch[v] = 0 (genesis age is 0)
        }
        bytes32 epochRoot = digestFor(0, root);
        rootOf[0] = root;
        epochRootOf[0] = epochRoot;
        changedEntriesOf[0] = 500;
        latestEpoch = 0;
        initialized = true;
        emit Genesis(root, epochRoot);
    }

    /// @notice A verified diff advances the epoch and refreshes only the changed
    ///         validators; unchanged leaves keep their old `lastChangedEpoch`.
    function transition(FrontierProof calldata d) external {
        if (msg.sender != sequencer) revert NotSequencer(msg.sender);
        if (!initialized) revert NotInitialized();
        if (d.newRoot == bytes32(0)) revert ZeroRoot();
        uint256 oldEpoch = latestEpoch;
        bytes32 expectedOld = rootOf[oldEpoch];
        if (d.oldRoot != expectedOld) revert OldRootMismatch(expectedOld, d.oldRoot);

        uint256 n = d.indices.length;
        if (n > 50) revert TooManyChanges(n);
        bool ok = verifier.verifyDiff(
            d.oldRoot,
            d.newRoot,
            d.indices,
            d.oldLeaves,
            d.newLeaves,
            d.boundary,
            n
        );
        if (!ok) revert DiffRejected();

        uint256 newEpoch = oldEpoch + 1;
        for (uint256 i = 0; i < n; ++i) {
            address v = validatorAt[d.indices[i]];
            if (v == address(0)) revert ZeroValidator();
            lastChangedEpoch[v] = newEpoch;
        }

        bytes32 epochRoot = digestFor(newEpoch, d.newRoot);
        rootOf[newEpoch] = d.newRoot;
        epochRootOf[newEpoch] = epochRoot;
        changedEntriesOf[newEpoch] = uint32(n);
        latestEpoch = newEpoch;
        emit Transition(newEpoch, d.oldRoot, d.newRoot, epochRoot, uint32(n));
    }


    /// @notice Stable D-7 leaf for admission: keccak256(abi.encodePacked(address, norm)).
    function leafFor(address validator, uint256 norm) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(validator, norm));
    }

    /// @notice Path fold identical to AVIPRegistry.verifyEntry; used by the
    ///         manager for per-validator admission against the same tree root.
    function verifyEntry(bytes32 root, bytes32 leaf, bytes32[] calldata proof) public pure returns (bool) {
        if (root == bytes32(0)) return false;
        bytes32 node = keccak256(abi.encodePacked(leaf));
        for (uint256 i = 0; i < proof.length; ++i) {
            bytes32 sibling = proof[i];
            node = node < sibling
                ? keccak256(abi.encodePacked(node, sibling))
                : keccak256(abi.encodePacked(sibling, node));
        }
        return node == root;
    }

    /// @notice Age of a known validator's leaf in epochs; max for unknown.
    function ageOf(address v) public view returns (uint256) {
        if (!known[v]) return type(uint256).max;
        return latestEpoch - lastChangedEpoch[v];
    }

    /// @notice Admission eligibility under the P-21 age rule: known validator and
    ///         leaf age <= maxAge. This is eligibility only; it does not eject an
    ///         already admitted validator and does not prove the leaf is honest.
    function isFresh(address v) external view returns (bool) {
        if (!initialized || !known[v]) return false;
        return latestEpoch - lastChangedEpoch[v] <= maxAge;
    }
}
