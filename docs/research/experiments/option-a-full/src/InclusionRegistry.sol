// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// RESEARCH PROTOTYPE (T2g) — one keccak tree root for admission and fraud.
// Leaf: keccak256(abi.encodePacked(address, norm)), stable across epochs, the
// data layer's existing leaf. Epoch is bound by the epoch digest
// keccak256(abi.encodePacked(uint256 epoch, bytes32 root)), the data layer's
// existing digest. Epoch in the leaf would change all leaves per epoch and break
// changedEntries <= 50 (P-12/freshness). Not production.

interface IInclusionRegistry {
    function latestEpoch() external view returns (uint256);
    function rootOf(uint256 epoch) external view returns (bytes32);
    function epochRootOf(uint256 epoch) external view returns (bytes32);
    function leafFor(address validator, uint256 norm) external pure returns (bytes32);
    function verifyEntry(bytes32 root, bytes32 leaf, bytes32[] calldata proof) external pure returns (bool);
}

contract InclusionRegistry is IInclusionRegistry {
    mapping(uint256 => bytes32) public rootOf;
    mapping(uint256 => bytes32) public epochRootOf;
    uint256 public latestEpoch;

    event RootPosted(uint256 indexed epoch, bytes32 root, bytes32 epochRoot);

    error ZeroRoot();

    /// @notice `keccak256(abi.encodePacked(uint256 epoch, bytes32 root))`, the
    ///         data layer's epoch digest. Binds the epoch to the tree root.
    function digestFor(uint256 epoch, bytes32 root) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(epoch, root));
    }

    /// @notice Post one tree root per epoch; the latest epoch is the admission epoch.
    function postRoot(uint256 epoch, bytes32 root) external {
        if (root == bytes32(0)) revert ZeroRoot();
        bytes32 epochRoot = digestFor(epoch, root);
        rootOf[epoch] = root;
        epochRootOf[epoch] = epochRoot;
        if (epoch > latestEpoch) latestEpoch = epoch;
        emit RootPosted(epoch, root, epochRoot);
    }

    /// @notice D-7 schema: validator address and norm inside the leaf; the epoch
    ///         is bound by `epochRootOf`, not by the leaf (stable leaves).
    function leafFor(address validator, uint256 norm) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(validator, norm));
    }

    /// @notice Exact fold of `AVIPRegistry.verifyEntry` (M1/R5-1), over the same root.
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
}
