// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MerkleDiffFrontier} from "../src/MerkleDiffFrontier.sol";
import {EpochFrontierRegistry} from "../src/EpochFrontierRegistry.sol";

interface Vm {
    function prank(address sender) external;
}

contract EpochFrontierRegistryTest {
    event log_named_uint(string key, uint256 val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;

    MerkleDiffFrontier internal verifier;
    EpochFrontierRegistry internal registry;
    address internal sequencer = address(0x5E0);

    function setUp() public {
        verifier = new MerkleDiffFrontier();
        registry = new EpochFrontierRegistry(address(verifier), sequencer);
    }

    function _norm(uint256 i) internal pure returns (uint256) {
        if (i == 1) return 5e17;
        if (i == 499) return 4e17;
        return 6e17;
    }

    function _leaf(uint256 i, uint256 norm) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(address(uint160(0x1000 + i)), norm));
    }

    function _levels(uint256 nChanged, uint256 newNorm) internal pure returns (bytes32[][] memory levels) {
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

    function _levelsExtra(uint256 extra) internal pure returns (bytes32[][] memory levels) {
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

    function _unique(uint256[] memory idx, uint256 level) internal pure returns (uint256[] memory out) {
        uint256[] memory tmp = new uint256[](idx.length);
        uint256 c;
        for (uint256 i = 0; i < idx.length; ++i) {
            uint256 p = idx[i] >> level;
            if (c == 0 || tmp[c - 1] != p) {
                tmp[c] = p;
                ++c;
            }
        }
        out = new uint256[](c);
        for (uint256 i = 0; i < c; ++i) out[i] = tmp[i];
    }

    function _has(uint256[] memory arr, uint256 x) internal pure returns (bool) {
        for (uint256 i = 0; i < arr.length; ++i) if (arr[i] == x) return true;
        return false;
    }

    function _boundary(bytes32[][] memory oldLevels, uint256[] memory indices)
        internal
        pure
        returns (bytes32[] memory out)
    {
        bytes32[] memory tmp = new bytes32[](indices.length * 10);
        uint256 c;
        for (uint256 level = 0; level < 9; ++level) {
            uint256[] memory pos = _unique(indices, level);
            for (uint256 j = 0; j < pos.length; ++j) {
                uint256 sib = pos[j] ^ 1;
                if (!_has(pos, sib)) {
                    tmp[c] = oldLevels[level][sib];
                    ++c;
                }
            }
        }
        out = new bytes32[](c);
        for (uint256 i = 0; i < c; ++i) out[i] = tmp[i];
    }

    function _leaves(uint256[] memory idx, bool isNew) internal pure returns (bytes32[] memory out) {
        out = new bytes32[](idx.length);
        for (uint256 i = 0; i < idx.length; ++i) out[i] = _leaf(idx[i], isNew ? 65e16 : _norm(idx[i]));
    }

    function _changeSet(uint256 n) internal pure returns (uint256[] memory idx) {
        idx = new uint256[](n);
        for (uint256 i = 0; i < n; ++i) idx[i] = i;
    }

    function _proof(uint256 n, bytes32[][] memory oldLevels, bytes32[][] memory newLevels)
        internal
        pure
        returns (EpochFrontierRegistry.FrontierProof memory d)
    {
        uint256[] memory idx = _changeSet(n);
        d.oldRoot = oldLevels[9][0];
        d.newRoot = newLevels[9][0];
        d.indices = idx;
        d.oldLeaves = _leaves(idx, false);
        d.newLeaves = _leaves(idx, true);
        d.boundary = _boundary(oldLevels, idx);
    }

    function _try(EpochFrontierRegistry.FrontierProof memory d) internal returns (bool ok) {
        vm.prank(sequencer);
        (ok,) = address(registry).call(abi.encodeCall(EpochFrontierRegistry.transition, (d)));
    }

    function test_acceptsThreeAndDerivesCount() public {
        bytes32[][] memory oldL = _levels(0, 0);
        bytes32[][] memory newL = _levels(3, 65e16);
        vm.prank(sequencer);
        registry.postGenesis(oldL[9][0]);
        EpochFrontierRegistry.FrontierProof memory d = _proof(3, oldL, newL);
        vm.prank(sequencer);
        uint256 g = gasleft();
        registry.transition(d);
        uint256 gas = g - gasleft();
        require(registry.changedEntriesOf(1) == 3, "count");
        require(registry.rootOf(1) == d.newRoot, "root");
        emit log_named_uint("frontier transition gas (3 changes)", gas);
    }

    function test_rejectsUnlistedChange() public {
        bytes32[][] memory oldL = _levels(0, 0);
        bytes32[][] memory newL = _levelsExtra(7);
        vm.prank(sequencer);
        registry.postGenesis(oldL[9][0]);
        EpochFrontierRegistry.FrontierProof memory d = _proof(3, oldL, newL);
        require(!_try(d), "unlisted change accepted");
    }

    function test_rejects51Changes() public {
        bytes32[][] memory oldL = _levels(0, 0);
        bytes32[][] memory newL = _levels(51, 65e16);
        vm.prank(sequencer);
        registry.postGenesis(oldL[9][0]);
        EpochFrontierRegistry.FrontierProof memory d = _proof(51, oldL, newL);
        require(!_try(d), "51 changes accepted");
    }

    function test_rejectsOldRootAndNonSequencer() public {
        bytes32[][] memory oldL = _levels(0, 0);
        bytes32[][] memory newL = _levels(2, 65e16);
        vm.prank(sequencer);
        registry.postGenesis(oldL[9][0]);
        EpochFrontierRegistry.FrontierProof memory d = _proof(2, oldL, newL);
        d.oldRoot = bytes32(uint256(oldL[9][0]) ^ 1);
        require(!_try(d), "wrong old root accepted");
        d.oldRoot = oldL[9][0];
        vm.prank(address(0xBAD));
        (bool ok,) = address(registry).call(abi.encodeCall(EpochFrontierRegistry.transition, (d)));
        require(!ok, "non-sequencer accepted");
    }

    function test_zeroChange() public {
        bytes32[][] memory oldL = _levels(0, 0);
        vm.prank(sequencer);
        registry.postGenesis(oldL[9][0]);
        EpochFrontierRegistry.FrontierProof memory d;
        d.oldRoot = oldL[9][0];
        d.newRoot = oldL[9][0];
        d.indices = new uint256[](0);
        d.oldLeaves = new bytes32[](0);
        d.newLeaves = new bytes32[](0);
        d.boundary = new bytes32[](0);
        vm.prank(sequencer);
        registry.transition(d);
        require(registry.changedEntriesOf(1) == 0, "count");
    }

    function test_gasScalingTransitions() public {
        bytes32[][] memory oldL = _levels(0, 0);
        uint256[3] memory counts = [uint256(1), 10, 50];
        for (uint256 c = 0; c < counts.length; ++c) {
            uint256 n = counts[c];
            EpochFrontierRegistry reg = new EpochFrontierRegistry(address(verifier), sequencer);
            vm.prank(sequencer);
            reg.postGenesis(oldL[9][0]);
            bytes32[][] memory newL = _levels(n, 65e16);
            EpochFrontierRegistry.FrontierProof memory d = _proof(n, oldL, newL);
            vm.prank(sequencer);
            uint256 g = gasleft();
            reg.transition(d);
            uint256 gas = g - gasleft();
            require(reg.changedEntriesOf(1) == n, "count");
            emit log_named_uint("changed count", n);
            emit log_named_uint("frontier transition gas", gas);
        }
    }
}
