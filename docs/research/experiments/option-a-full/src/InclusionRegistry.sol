// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// RESEARCH PROTOTYPE (T2g) — one keccak root for admission and fraud.
// Leaf schema: keccak256(abi.encode(epoch, validator, norm)). Not production.

interface IInclusionRegistry {
    function latestEpoch() external view returns (uint256);
    function rootOf(uint256 epoch) external view returns (bytes32);
    function verifyEntry(bytes32 root, bytes32 leaf, bytes32[] calldata proof) external pure returns (bool);
}

contract InclusionRegistry is IInclusionRegistry {
    mapping(uint256 => bytes32) public rootOf;
    uint256 public latestEpoch;

    event RootPosted(uint256 indexed epoch, bytes32 root);

    error ZeroRoot();
    error EpochNotAdvancing(uint256 epoch, uint256 latest);

    /// @notice Post one root per epoch; the latest epoch is the admission epoch.
    function postRoot(uint256 epoch, bytes32 root) external {
        if (root == bytes32(0)) revert ZeroRoot();
        rootOf[epoch] = root;
        if (epoch > latestEpoch) latestEpoch = epoch;
        emit RootPosted(epoch, root);
    }

    /// @notice D-7 schema: the epoch and the validator address are inside the leaf.
    function leafFor(uint256 epoch, address validator, uint256 norm) public pure returns (bytes32) {
        return keccak256(abi.encode(epoch, validator, norm));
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
