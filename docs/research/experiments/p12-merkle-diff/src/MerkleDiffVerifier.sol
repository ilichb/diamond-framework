// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MerkleDiffVerifier (P-12 research prototype)
/// @notice Binds a declared `changedEntries` count to the actual delta between
///         two epoch tree roots, without a ZK circuit.
///
/// Proof shape: for each changed entry i, the verifier gets its index, its old
/// and new leaf, and its old/new sibling paths (depth 9, 512-leaf tree), packed
/// in flat arrays (`i * 9 + level`). It reconstructs both roots. For every
/// sibling node that contains NO changed index (not an ancestor of any listed
/// changed leaf), old and new sibling hashes must be equal: that is the proof
/// that no unlisted leaf changed. Changed indices are strictly increasing, so
/// membership of a sibling in the changed-node set at each level is a binary
/// search (O(n log n * depth) instead of O(n^2 * depth)).
///
/// The current tensor is public, so revealing old/new leaves of changed entries
/// is acceptable; this does not provide privacy. P-21 (leaf age) is separate.
contract MerkleDiffVerifier {
    uint256 public constant DEPTH = 9;
    uint256 public constant TENSOR_ENTRIES = 500;
    uint256 public constant TREE_LEAVES = 512;
    uint256 public constant MAX_DELTA_ENTRIES = 50;

    error LengthMismatch();
    error TooManyChanges(uint256 count);
    error IndexOutOfRange(uint256 index);
    error NotSorted();
    error UnchangedLeaf(uint256 index);
    error BadPath(uint256 index, uint256 pathLength);

    /// @notice True iff `newRoot` is obtained from `oldRoot` by changing exactly
    ///         the listed entries, and `declaredChanged` equals that list length.
    function verifyDiff(
        bytes32 oldRoot,
        bytes32 newRoot,
        uint256[] calldata indices,
        bytes32[] calldata oldLeaves,
        bytes32[] calldata newLeaves,
        bytes32[] calldata oldPathFlat,
        bytes32[] calldata newPathFlat,
        uint256 declaredChanged
    ) external pure returns (bool) {
        uint256 n = indices.length;
        if (
            n != oldLeaves.length || n != newLeaves.length || n != oldPathFlat.length / DEPTH
                || n != newPathFlat.length / DEPTH || oldPathFlat.length != n * DEPTH
                || newPathFlat.length != n * DEPTH
        ) revert LengthMismatch();
        if (declaredChanged != n) revert LengthMismatch();
        if (n > MAX_DELTA_ENTRIES) revert TooManyChanges(n);
        if (n == 0) return oldRoot == newRoot;

        for (uint256 i = 0; i < n; ++i) {
            if (indices[i] >= TENSOR_ENTRIES) revert IndexOutOfRange(indices[i]);
            if (i > 0 && indices[i] <= indices[i - 1]) revert NotSorted();
            if (oldLeaves[i] == newLeaves[i]) revert UnchangedLeaf(indices[i]);

            for (uint256 level = 0; level < DEPTH; ++level) {
                uint256 sibling = (indices[i] >> level) ^ 1;
                if (!_hasChangedNode(indices, level, sibling)) {
                    if (oldPathFlat[i * DEPTH + level] != newPathFlat[i * DEPTH + level]) return false;
                }
            }
            if (_fold(oldLeaves[i], oldPathFlat, i) != oldRoot) return false;
            if (_fold(newLeaves[i], newPathFlat, i) != newRoot) return false;
        }
        return true;
    }

    /// @dev `indices` is strictly increasing, so `indices[j] >> level` and
    ///      `indices[j] >> (level+1)` are non-decreasing.
    function _hasChangedNode(uint256[] calldata indices, uint256 level, uint256 sibling)
        internal
        pure
        returns (bool)
    {
        uint256 lo = 0;
        uint256 hi = indices.length;
        while (lo < hi) {
            uint256 mid = (lo + hi) >> 1;
            uint256 node = indices[mid] >> level;
            if (node < sibling) lo = mid + 1;
            else hi = mid;
        }
        return lo < indices.length && (indices[lo] >> level) == sibling;
    }

    function _fold(bytes32 leaf, bytes32[] calldata flat, uint256 entry)
        internal
        pure
        returns (bytes32 node)
    {
        node = keccak256(abi.encodePacked(leaf));
        for (uint256 level = 0; level < DEPTH; ++level) {
            bytes32 sibling = flat[entry * DEPTH + level];
            node = node < sibling
                ? keccak256(abi.encodePacked(node, sibling))
                : keccak256(abi.encodePacked(sibling, node));
        }
    }
}
