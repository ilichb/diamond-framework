// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// RESEARCH PROTOTYPE — P-12 integrated epoch transition. Not production.

import {MerkleDiffVerifier} from "./MerkleDiffVerifier.sol";

/// @notice Epoch registry that only advances on a verified Merkle diff. The
///         sequencer cannot choose `changedEntries`: the registry derives it from
///         the proof length and enforces `<= 50` (genesis is 500).
contract EpochDiffRegistry {
    struct DiffProof {
        bytes32 oldRoot;
        bytes32 newRoot;
        uint256[] indices;
        bytes32[] oldLeaves;
        bytes32[] newLeaves;
        bytes32[] oldPathFlat;
        bytes32[] newPathFlat;
    }

    MerkleDiffVerifier public immutable verifier;
    address public immutable sequencer;

    mapping(uint256 => bytes32) public rootOf;
    mapping(uint256 => bytes32) public epochRootOf;
    mapping(uint256 => uint32) public changedEntriesOf;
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
    error OldRootMismatch(bytes32 expected, bytes32 got);
    error DiffRejected();
    error TooManyChanges(uint256 count);

    constructor(address verifier_, address sequencer_) {
        verifier = MerkleDiffVerifier(verifier_);
        sequencer = sequencer_;
    }

    function digestFor(uint256 epoch, bytes32 root) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(epoch, root));
    }

    /// @notice Epoch 0: 500 entries; no diff against a previous root.
    function postGenesis(bytes32 root) external {
        if (msg.sender != sequencer) revert NotSequencer(msg.sender);
        if (initialized) revert AlreadyInitialized();
        if (root == bytes32(0)) revert ZeroRoot();
        bytes32 epochRoot = digestFor(0, root);
        rootOf[0] = root;
        epochRootOf[0] = epochRoot;
        changedEntriesOf[0] = 500;
        latestEpoch = 0;
        initialized = true;
        emit Genesis(root, epochRoot);
    }

    /// @notice Epoch e+1: verifies the diff from `rootOf[e]` and stores the new
    ///         root; `changedEntries` is the proof length, not a caller argument.
    function transition(DiffProof calldata d) external {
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
            d.oldPathFlat,
            d.newPathFlat,
            n
        );
        if (!ok) revert DiffRejected();

        uint256 newEpoch = oldEpoch + 1;
        bytes32 epochRoot = digestFor(newEpoch, d.newRoot);
        rootOf[newEpoch] = d.newRoot;
        epochRootOf[newEpoch] = epochRoot;
        changedEntriesOf[newEpoch] = uint32(n);
        latestEpoch = newEpoch;
        emit Transition(newEpoch, d.oldRoot, d.newRoot, epochRoot, uint32(n));
    }
}
