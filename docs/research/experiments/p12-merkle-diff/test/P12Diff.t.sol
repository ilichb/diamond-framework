// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MerkleDiffVerifier} from "../src/MerkleDiffVerifier.sol";

interface Vm {
    function prank(address sender) external;
}

contract P12DiffTest {
    event log_named_uint(string key, uint256 val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;

    MerkleDiffVerifier internal verifier;

    function setUp() public {
        verifier = new MerkleDiffVerifier();
    }

    function _norm(uint256 i) internal pure returns (uint256) {
        if (i == 1) return 5e17;
        if (i == 499) return 4e17;
        return 6e17;
    }

    function _normNew(uint256 i) internal pure returns (uint256) {
        // Changed entries for a 3-change scenario.
        if (i == 0) return 65e16;
        if (i == 10) return 7e17;
        if (i == 20) return 55e17 / 10;
        return _norm(i);
    }

    function _leaf(uint256 i, bool isNew) internal pure returns (bytes32) {
        address v = address(uint160(0x1000 + i));
        uint256 norm = isNew ? _normNew(i) : _norm(i);
        return keccak256(abi.encodePacked(v, norm));
    }

    function _buildTree(bool isNew)
        internal
        pure
        returns (bytes32 root, bytes32[][] memory paths)
    {
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            level[i] = keccak256(abi.encodePacked(_leaf(i, isNew)));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) {
            level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        }
        paths = new bytes32[][](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) paths[i] = new bytes32[](9);
        uint256[] memory pos = new uint256[](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) pos[i] = i;
        uint256 len = N_TREE;
        uint256 depth = 0;
        while (len > 1) {
            for (uint256 i = 0; i < N_ENTRIES; ++i) {
                paths[i][depth] = level[pos[i] ^ 1];
                pos[i] >>= 1;
            }
            uint256 nextLen = len / 2;
            for (uint256 i = 0; i < nextLen; ++i) {
                bytes32 a = level[2 * i];
                bytes32 b = level[2 * i + 1];
                level[i] = a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
            }
            len = nextLen;
            depth++;
        }
        root = level[0];
    }

    function _changed3() internal pure returns (uint256[] memory idx) {
        idx = new uint256[](3);
        idx[0] = 0;
        idx[1] = 10;
        idx[2] = 20;
    }

    function _paths(bytes32[][] memory all, uint256[] memory idx)
        internal
        pure
        returns (bytes32[][] memory out)
    {
        out = new bytes32[][](idx.length);
        for (uint256 i = 0; i < idx.length; ++i) out[i] = all[idx[i]];
    }

    function _flat(bytes32[][] memory paths) internal pure returns (bytes32[] memory out) {
        uint256 n = paths.length;
        out = new bytes32[](n * 9);
        for (uint256 i = 0; i < n; ++i) {
            for (uint256 level = 0; level < 9; ++level) out[i * 9 + level] = paths[i][level];
        }
    }

    function _leaves(uint256[] memory idx, bool isNew) internal pure returns (bytes32[] memory out) {
        out = new bytes32[](idx.length);
        for (uint256 i = 0; i < idx.length; ++i) out[i] = _leaf(idx[i], isNew);
    }

    function _verify(
        bytes32 oldRoot,
        bytes32 newRoot,
        uint256[] memory idx,
        bytes32[] memory oldLeaves,
        bytes32[] memory newLeaves,
        bytes32[][] memory oldPaths,
        bytes32[][] memory newPaths,
        uint256 declared
    ) internal view returns (bool ok, bool result) {
        bytes memory data;
        (ok, data) = address(verifier).staticcall(
            abi.encodeCall(
                MerkleDiffVerifier.verifyDiff,
                (oldRoot, newRoot, idx, oldLeaves, newLeaves, _flat(oldPaths), _flat(newPaths), declared)
            )
        );
        if (ok && data.length >= 32) result = abi.decode(data, (bool));
    }

    function test_acceptsThreeChangedEntries() public {
        (bytes32 oldRoot, bytes32[][] memory oldAll) = _buildTree(false);
        (bytes32 newRoot, bytes32[][] memory newAll) = _buildTree(true);
        uint256[] memory idx = _changed3();
        (bool ok, bool res) = _verify(
            oldRoot,
            newRoot,
            idx,
            _leaves(idx, false),
            _leaves(idx, true),
            _paths(oldAll, idx),
            _paths(newAll, idx),
            3
        );
        require(ok && res, "valid diff rejected");
    }

    function test_rejectsUnlistedChange() public {
        // New tree has the 3 listed changes + extra change at index 7.
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            uint256 norm = _normNew(i);
            if (i == 7) norm = 8e17; // unlisted change
            address v = address(uint160(0x1000 + i));
            level[i] = keccak256(abi.encodePacked(keccak256(abi.encodePacked(v, norm))));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        bytes32[][] memory all = new bytes32[][](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) all[i] = new bytes32[](9);
        uint256[] memory pos = new uint256[](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) pos[i] = i;
        uint256 len = N_TREE;
        uint256 depth = 0;
        while (len > 1) {
            for (uint256 i = 0; i < N_ENTRIES; ++i) {
                all[i][depth] = level[pos[i] ^ 1];
                pos[i] >>= 1;
            }
            uint256 nextLen = len / 2;
            for (uint256 i = 0; i < nextLen; ++i) {
                bytes32 a = level[2 * i];
                bytes32 b = level[2 * i + 1];
                level[i] = a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
            }
            len = nextLen;
            depth++;
        }
        (bytes32 oldRoot, bytes32[][] memory oldAll) = _buildTree(false);
        uint256[] memory idx = _changed3();
        (bool ok, bool res) = _verify(
            oldRoot,
            level[0],
            idx,
            _leaves(idx, false),
            _leaves(idx, true),
            _paths(oldAll, idx),
            _paths(all, idx),
            3
        );
        require(ok && !res, "unlisted change accepted");
    }

    function test_rejectsDeclaredMismatch() public {
        (bytes32 oldRoot, bytes32[][] memory oldAll) = _buildTree(false);
        (bytes32 newRoot, bytes32[][] memory newAll) = _buildTree(true);
        uint256[] memory idx = _changed3();
        (bool ok, bool res) = _verify(
            oldRoot,
            newRoot,
            idx,
            _leaves(idx, false),
            _leaves(idx, true),
            _paths(oldAll, idx),
            _paths(newAll, idx),
            2
        );
        require(!ok, "mismatched declared count accepted");
    }

    function test_zeroChanges() public {
        (bytes32 oldRoot, ) = _buildTree(false);
        uint256[] memory empty = new uint256[](0);
        bytes32[] memory emptyLeaves = new bytes32[](0);
        bytes32[][] memory emptyPaths = new bytes32[][](0);
        (bool ok, bool res) = _verify(oldRoot, oldRoot, empty, emptyLeaves, emptyLeaves, emptyPaths, emptyPaths, 0);
        require(ok && res, "empty diff rejected");
    }

    function test_gasScaling() public {
        (bytes32 oldRoot, bytes32[][] memory oldAll) = _buildTree(false);
        (bytes32 newRoot, bytes32[][] memory newAll) = _buildTree(true);
        uint256[] memory idx = _changed3();
        bytes32[] memory oldLeaves = _leaves(idx, false);
        bytes32[] memory newLeaves = _leaves(idx, true);
        bytes32[][] memory oldP = _paths(oldAll, idx);
        bytes32[][] memory newP = _paths(newAll, idx);

        bytes32[] memory oldFlat = _flat(oldP);
        bytes32[] memory newFlat = _flat(newP);
        uint256 g0 = gasleft();
        bool res = verifier.verifyDiff(oldRoot, newRoot, idx, oldLeaves, newLeaves, oldFlat, newFlat, 3);
        uint256 gas3 = g0 - gasleft();
        require(res, "diff");
        emit log_named_uint("verifyDiff gas (3 changed)", gas3);
        emit log_named_uint("declared changed", 3);
        emit log_named_uint("tree depth", 9);
    }

    function _buildTreeChanged(uint256 nChanged)
        internal
        pure
        returns (bytes32 root, bytes32[][] memory paths)
    {
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            address v = address(uint160(0x1000 + i));
            uint256 norm = i < nChanged ? 65e16 : _norm(i);
            level[i] = keccak256(abi.encodePacked(keccak256(abi.encodePacked(v, norm))));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        paths = new bytes32[][](nChanged);
        uint256[] memory pos = new uint256[](nChanged);
        for (uint256 i = 0; i < nChanged; ++i) {
            paths[i] = new bytes32[](9);
            pos[i] = i;
        }
        uint256 len = N_TREE;
        uint256 depth = 0;
        while (len > 1) {
            for (uint256 i = 0; i < nChanged; ++i) {
                paths[i][depth] = level[pos[i] ^ 1];
                pos[i] >>= 1;
            }
            uint256 nextLen = len / 2;
            for (uint256 i = 0; i < nextLen; ++i) {
                bytes32 a = level[2 * i];
                bytes32 b = level[2 * i + 1];
                level[i] = a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
            }
            len = nextLen;
            depth++;
        }
        root = level[0];
    }

    function test_gasScalingManyChanges() public {
        (bytes32 oldRoot, bytes32[][] memory oldAll) = _buildTree(false);
        uint256[3] memory counts = [uint256(1), 10, 50];
        for (uint256 c = 0; c < counts.length; ++c) {
            uint256 n = counts[c];
            (bytes32 newRoot, bytes32[][] memory newPaths) = _buildTreeChanged(n);
            bytes32[] memory oldLeaves = new bytes32[](n);
            bytes32[] memory newLeaves = new bytes32[](n);
            uint256[] memory idx = new uint256[](n);
            for (uint256 i = 0; i < n; ++i) {
                idx[i] = i;
                oldLeaves[i] = _leaf(i, false);
                newLeaves[i] = keccak256(abi.encodePacked(address(uint160(0x1000 + i)), uint256(65e16)));
            }
            bytes32[][] memory oldP = new bytes32[][](n);
            for (uint256 i = 0; i < n; ++i) oldP[i] = oldAll[i];
            bytes32[] memory oldFlat = _flat(oldP);
            bytes32[] memory newFlat = _flat(newPaths);
            uint256 g = gasleft();
            bool res = verifier.verifyDiff(oldRoot, newRoot, idx, oldLeaves, newLeaves, oldFlat, newFlat, n);
            uint256 gas = g - gasleft();
            require(res, "diff");
            emit log_named_uint("changed count", n);
            emit log_named_uint("verifyDiff gas", gas);
        }
    }
}
