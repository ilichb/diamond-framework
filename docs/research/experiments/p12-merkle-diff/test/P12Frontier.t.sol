// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MerkleDiffFrontier} from "../src/MerkleDiffFrontier.sol";

contract P12FrontierTest {
    event log_named_uint(string key, uint256 val);

    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;
    MerkleDiffFrontier internal verifier;

    function setUp() public {
        verifier = new MerkleDiffFrontier();
    }

    function _norm(uint256 i) internal pure returns (uint256) {
        if (i == 1) return 5e17;
        if (i == 499) return 4e17;
        return 6e17;
    }

    function _leaf(uint256 i, uint256 norm) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(address(uint160(0x1000 + i)), norm));
    }

    /// @dev Builds tree levels: levels[0] = 512 bottom nodes, levels[9] = root.
    function _levels(uint256 nChanged, uint256 newNorm)
        internal
        pure
        returns (bytes32[][] memory levels)
    {
        levels = new bytes32[][](10);
        levels[0] = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            uint256 norm = i < nChanged ? newNorm : _norm(i);
            levels[0][i] = keccak256(abi.encodePacked(_leaf(i, norm)));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) levels[0][i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        uint256 len = N_TREE;
        for (uint256 level = 1; level <= 9; ++level) {
            uint256 nextLen = len / 2;
            levels[level] = new bytes32[](nextLen);
            for (uint256 i = 0; i < nextLen; ++i) {
                bytes32 a = levels[level - 1][2 * i];
                bytes32 b = levels[level - 1][2 * i + 1];
                levels[level][i] = a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
            }
            len = nextLen;
        }
    }

    function _uniquePositions(uint256[] memory indices, uint256 level)
        internal
        pure
        returns (uint256[] memory out)
    {
        uint256[] memory tmp = new uint256[](indices.length);
        uint256 count;
        for (uint256 i = 0; i < indices.length; ++i) {
            uint256 p = indices[i] >> level;
            if (count == 0 || tmp[count - 1] != p) {
                tmp[count] = p;
                ++count;
            }
        }
        out = new uint256[](count);
        for (uint256 i = 0; i < count; ++i) out[i] = tmp[i];
    }

    function _contains(uint256[] memory arr, uint256 x) internal pure returns (bool) {
        for (uint256 i = 0; i < arr.length; ++i) if (arr[i] == x) return true;
        return false;
    }

    /// @dev Frontier hashes from the old tree; for a valid diff they are shared.
    function _boundary(bytes32[][] memory oldLevels, uint256[] memory indices)
        internal
        pure
        returns (bytes32[] memory out)
    {
        uint256 max = indices.length * 10;
        bytes32[] memory tmp = new bytes32[](max);
        uint256 count;
        for (uint256 level = 0; level < 9; ++level) {
            uint256[] memory pos = _uniquePositions(indices, level);
            for (uint256 j = 0; j < pos.length; ++j) {
                uint256 sibling = pos[j] ^ 1;
                if (!_contains(pos, sibling)) {
                    tmp[count] = oldLevels[level][sibling];
                    ++count;
                }
            }
        }
        out = new bytes32[](count);
        for (uint256 i = 0; i < count; ++i) out[i] = tmp[i];
    }

    function _leaves(uint256[] memory indices, bool isNew)
        internal
        pure
        returns (bytes32[] memory out)
    {
        out = new bytes32[](indices.length);
        for (uint256 i = 0; i < indices.length; ++i) {
            uint256 norm = isNew ? 65e16 : _norm(indices[i]);
            out[i] = _leaf(indices[i], norm);
        }
    }

    function _levelsWithExtra(uint256 extra) internal pure returns (bytes32[][] memory levels) {
        levels = new bytes32[][](10);
        levels[0] = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            uint256 norm = i < 3 ? 65e16 : _norm(i);
            if (i == extra) norm = 8e17;
            levels[0][i] = keccak256(abi.encodePacked(_leaf(i, norm)));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) levels[0][i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        uint256 len = N_TREE;
        for (uint256 level = 1; level <= 9; ++level) {
            uint256 nextLen = len / 2;
            levels[level] = new bytes32[](nextLen);
            for (uint256 i = 0; i < nextLen; ++i) {
                bytes32 a = levels[level - 1][2 * i];
                bytes32 b = levels[level - 1][2 * i + 1];
                levels[level][i] = a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
            }
            len = nextLen;
        }
    }

    function test_acceptsThreeChanges() public {
        bytes32[][] memory oldLevels = _levels(0, 0);
        bytes32[][] memory newLevels = _levels(3, 65e16);
        uint256[] memory idx = new uint256[](3);
        idx[0] = 0;
        idx[1] = 1;
        idx[2] = 2;
        bytes32[] memory boundary = _boundary(oldLevels, idx);
        bytes32[] memory oldLeaves = _leaves(idx, false);
        bytes32[] memory newLeaves = _leaves(idx, true);
        uint256 g = gasleft();
        bool res = verifier.verifyDiff(oldLevels[9][0], newLevels[9][0], idx, oldLeaves, newLeaves, boundary, 3);
        uint256 gas = g - gasleft();
        require(res, "frontier diff rejected");
        emit log_named_uint("frontier verifyDiff gas (3 changed)", gas);
        emit log_named_uint("boundary words (3 changed)", boundary.length);
    }

    function test_rejectsUnlistedChange() public {
        bytes32[][] memory oldLevels = _levels(0, 0);
        bytes32[][] memory newLevels = _levelsWithExtra(7);
        uint256[] memory idx = new uint256[](3);
        idx[0] = 0;
        idx[1] = 1;
        idx[2] = 2;
        bytes32[] memory boundary = _boundary(oldLevels, idx);
        bytes32[] memory oldLeaves = _leaves(idx, false);
        bytes32[] memory newLeaves = _leaves(idx, true);
        bool res = verifier.verifyDiff(oldLevels[9][0], newLevels[9][0], idx, oldLeaves, newLeaves, boundary, 3);
        require(!res, "unlisted change accepted");
    }

    function test_rejectsDeclaredMismatch() public {
        bytes32[][] memory oldLevels = _levels(0, 0);
        bytes32[][] memory newLevels = _levels(3, 65e16);
        uint256[] memory idx = new uint256[](3);
        idx[0] = 0;
        idx[1] = 1;
        idx[2] = 2;
        bytes32[] memory boundary = _boundary(oldLevels, idx);
        bytes32[] memory oldLeaves = _leaves(idx, false);
        bytes32[] memory newLeaves = _leaves(idx, true);
        (bool ok,) = address(verifier).staticcall(
            abi.encodeCall(
                MerkleDiffFrontier.verifyDiff,
                (oldLevels[9][0], newLevels[9][0], idx, oldLeaves, newLeaves, boundary, 2)
            )
        );
        require(!ok, "declared mismatch accepted");
    }

    function test_zeroChanges() public {
        bytes32[][] memory oldLevels = _levels(0, 0);
        uint256[] memory empty = new uint256[](0);
        bytes32[] memory emptyLeaves = new bytes32[](0);
        bytes32[] memory emptyBoundary = new bytes32[](0);
        bool res = verifier.verifyDiff(oldLevels[9][0], oldLevels[9][0], empty, emptyLeaves, emptyLeaves, emptyBoundary, 0);
        require(res, "zero diff rejected");
    }

    function test_gasScaling() public {
        bytes32[][] memory oldLevels = _levels(0, 0);
        uint256[4] memory counts = [uint256(1), 3, 10, 50];
        for (uint256 c = 0; c < counts.length; ++c) {
            uint256 n = counts[c];
            uint256[] memory idx = new uint256[](n);
            for (uint256 i = 0; i < n; ++i) idx[i] = i;
            bytes32[][] memory newLevels = _levels(n, 65e16);
            bytes32[] memory boundary = _boundary(oldLevels, idx);
            bytes32[] memory oldLeaves = _leaves(idx, false);
            bytes32[] memory newLeaves = _leaves(idx, true);
            uint256 g = gasleft();
            bool res = verifier.verifyDiff(oldLevels[9][0], newLevels[9][0], idx, oldLeaves, newLeaves, boundary, n);
            uint256 gas = g - gasleft();
            require(res, "frontier diff");
            emit log_named_uint("changed count", n);
            emit log_named_uint("boundary words", boundary.length);
            emit log_named_uint("frontier gas", gas);
        }
    }
}
