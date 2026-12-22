// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MerkleDiffFrontier (P-12 compact proof prototype)
/// @notice Compact Merkle diff proof: changed leaves + frontier siblings instead
///         of two full paths per changed leaf.
///
/// At each level, the verifier works only over nodes that are ancestors of a
/// changed leaf. A sibling that is not such an ancestor is a frontier node: its
/// old and new hashes must be equal, and one copy is supplied. Frontier nodes
/// are consumed in deterministic order: for level 0..8, iterate the unique
/// changed-node positions in ascending order; for each, if its sibling is not
/// in the current changed-node set, consume the next frontier hash. Both roots
/// are reconstructed bottom-up from the shared frontier and the old/new changed
/// leaves.
contract MerkleDiffFrontier {
    uint256 public constant DEPTH = 9;
    uint256 public constant TENSOR_ENTRIES = 500;
    uint256 public constant TREE_LEAVES = 512;
    uint256 public constant MAX_DELTA_ENTRIES = 50;

    error LengthMismatch();
    error TooManyChanges(uint256 count);
    error IndexOutOfRange(uint256 index);
    error NotSorted();
    error UnchangedLeaf(uint256 index);
    error BoundaryLength();
    error RootMismatch();

    /// @notice `boundary` holds one shared hash per frontier sibling, consumed in
    ///         the deterministic order described above.
    function verifyDiff(
        bytes32 oldRoot,
        bytes32 newRoot,
        uint256[] calldata indices,
        bytes32[] calldata oldLeaves,
        bytes32[] calldata newLeaves,
        bytes32[] calldata boundary,
        uint256 declaredChanged
    ) external pure returns (bool) {
        uint256 n = indices.length;
        if (n != oldLeaves.length || n != newLeaves.length) revert LengthMismatch();
        if (declaredChanged != n) revert LengthMismatch();
        if (n > MAX_DELTA_ENTRIES) revert TooManyChanges(n);
        if (n == 0) {
            if (boundary.length != 0) revert BoundaryLength();
            return oldRoot == newRoot;
        }

        for (uint256 i = 0; i < n; ++i) {
            if (indices[i] >= TENSOR_ENTRIES) revert IndexOutOfRange(indices[i]);
            if (i > 0 && indices[i] <= indices[i - 1]) revert NotSorted();
            if (oldLeaves[i] == newLeaves[i]) revert UnchangedLeaf(indices[i]);
        }

        uint256[] memory pos = new uint256[](n);
        bytes32[] memory oldVals = new bytes32[](n);
        bytes32[] memory newVals = new bytes32[](n);
        for (uint256 i = 0; i < n; ++i) {
            pos[i] = indices[i];
            // Level 0 of the tree is the bottom node keccak256(leaf), not the raw
            // leaf (R5-1); the verifier consumes the same bottom nodes as paths.
            oldVals[i] = keccak256(abi.encodePacked(oldLeaves[i]));
            newVals[i] = keccak256(abi.encodePacked(newLeaves[i]));
        }

        uint256 bptr;
        uint256 m = n;
        for (uint256 level = 0; level < DEPTH; ++level) {
            uint256[] memory nextPos = new uint256[](m);
            bytes32[] memory nextOld = new bytes32[](m);
            bytes32[] memory nextNew = new bytes32[](m);
            uint256 nextCount;

            for (uint256 i = 0; i < m; ++i) {
                uint256 p = pos[i];
                uint256 siblingPos = p ^ 1;
                (bool found, uint256 j) = _find(pos, m, siblingPos);
                bytes32 siblingOld;
                bytes32 siblingNew;
                if (found) {
                    siblingOld = oldVals[j];
                    siblingNew = newVals[j];
                } else {
                    if (bptr >= boundary.length) revert BoundaryLength();
                    siblingOld = boundary[bptr];
                    siblingNew = siblingOld;
                    ++bptr;
                }

                bytes32 pairOld = _pair(oldVals[i], siblingOld);
                bytes32 pairNew = _pair(newVals[i], siblingNew);
                uint256 parentPos = p >> 1;
                if (nextCount > 0 && nextPos[nextCount - 1] == parentPos) {
                    // Two changed siblings produced the same parent; both
                    // computations must agree.
                    if (nextOld[nextCount - 1] != pairOld || nextNew[nextCount - 1] != pairNew) {
                        revert RootMismatch();
                    }
                } else {
                    nextPos[nextCount] = parentPos;
                    nextOld[nextCount] = pairOld;
                    nextNew[nextCount] = pairNew;
                    ++nextCount;
                }
            }

            pos = new uint256[](nextCount);
            oldVals = new bytes32[](nextCount);
            newVals = new bytes32[](nextCount);
            for (uint256 i = 0; i < nextCount; ++i) {
                pos[i] = nextPos[i];
                oldVals[i] = nextOld[i];
                newVals[i] = nextNew[i];
            }
            m = nextCount;
        }

        if (bptr != boundary.length) revert BoundaryLength();
        if (m != 1) revert RootMismatch();
        return oldVals[0] == oldRoot && newVals[0] == newRoot;
    }

    function _find(uint256[] memory pos, uint256 m, uint256 target)
        private
        pure
        returns (bool found, uint256 index)
    {
        uint256 lo = 0;
        uint256 hi = m;
        while (lo < hi) {
            uint256 mid = (lo + hi) >> 1;
            if (pos[mid] < target) lo = mid + 1;
            else hi = mid;
        }
        if (lo < m && pos[lo] == target) return (true, lo);
        return (false, 0);
    }

    function _pair(bytes32 a, bytes32 b) private pure returns (bytes32) {
        return a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
    }
}
