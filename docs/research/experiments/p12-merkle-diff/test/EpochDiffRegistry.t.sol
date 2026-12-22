// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MerkleDiffVerifier} from "../src/MerkleDiffVerifier.sol";
import {EpochDiffRegistry} from "../src/EpochDiffRegistry.sol";

interface Vm {
    function prank(address sender) external;
}

contract EpochDiffRegistryTest {
    event log_named_uint(string key, uint256 val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;

    MerkleDiffVerifier internal verifier;
    EpochDiffRegistry internal registry;
    address internal sequencer = address(0x5E0);

    function setUp() public {
        verifier = new MerkleDiffVerifier();
        registry = new EpochDiffRegistry(address(verifier), sequencer);
    }

    function _norm(uint256 i) internal pure returns (uint256) {
        if (i == 1) return 5e17;
        if (i == 499) return 4e17;
        return 6e17;
    }

    function _leaf(uint256 i, uint256 norm) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(address(uint160(0x1000 + i)), norm));
    }

    function _tree(uint256[] memory changed, uint256 newNorm)
        internal
        pure
        returns (bytes32 root, bytes32[][] memory paths)
    {
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            uint256 norm = _norm(i);
            for (uint256 j = 0; j < changed.length; ++j) {
                if (changed[j] == i) {
                    norm = newNorm;
                    break;
                }
            }
            level[i] = keccak256(abi.encodePacked(_leaf(i, norm)));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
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

    function _flat(bytes32[][] memory paths, uint256[] memory idx) internal pure returns (bytes32[] memory out) {
        out = new bytes32[](idx.length * 9);
        for (uint256 i = 0; i < idx.length; ++i) {
            for (uint256 level = 0; level < 9; ++level) out[i * 9 + level] = paths[idx[i]][level];
        }
    }

    function _changeSet(uint256 n) internal pure returns (uint256[] memory idx) {
        idx = new uint256[](n);
        for (uint256 i = 0; i < n; ++i) idx[i] = i;
    }

    function _diffFor(uint256[] memory changed, uint256 newNorm, bytes32 oldRoot, bytes32[][] memory oldPaths)
        internal
        pure
        returns (EpochDiffRegistry.DiffProof memory d)
    {
        (bytes32 newRoot, bytes32[][] memory newPaths) = _tree(changed, newNorm);
        d.oldRoot = oldRoot;
        d.newRoot = newRoot;
        d.indices = changed;
        d.oldLeaves = new bytes32[](changed.length);
        d.newLeaves = new bytes32[](changed.length);
        for (uint256 i = 0; i < changed.length; ++i) {
            d.oldLeaves[i] = _leaf(changed[i], _norm(changed[i]));
            d.newLeaves[i] = _leaf(changed[i], newNorm);
        }
        d.oldPathFlat = _flat(oldPaths, changed);
        d.newPathFlat = _flat(newPaths, changed);
    }

    function _tryTransition(EpochDiffRegistry.DiffProof memory d) internal returns (bool ok) {
        vm.prank(sequencer);
        (ok,) = address(registry).call(abi.encodeCall(EpochDiffRegistry.transition, (d)));
    }

    function test_acceptsThreeChangesAndDerivesCount() public {
        uint256[] memory none = new uint256[](0);
        (bytes32 oldRoot, bytes32[][] memory oldPaths) = _tree(none, 0);
        vm.prank(sequencer);
        registry.postGenesis(oldRoot);
        uint256[] memory changed = _changeSet(3);
        EpochDiffRegistry.DiffProof memory d = _diffFor(changed, 65e16, oldRoot, oldPaths);
        vm.prank(sequencer);
        uint256 g = gasleft();
        registry.transition(d);
        uint256 gas = g - gasleft();
        require(registry.latestEpoch() == 1, "epoch");
        require(registry.changedEntriesOf(1) == 3, "count not derived");
        require(registry.rootOf(1) == d.newRoot, "root");
        require(registry.epochRootOf(1) == keccak256(abi.encodePacked(uint256(1), d.newRoot)), "epoch root");
        emit log_named_uint("transition gas (3 changes, registry + verifier)", gas);
    }

    function test_rejectsUnlistedChange() public {
        uint256[] memory none = new uint256[](0);
        (bytes32 oldRoot, bytes32[][] memory oldPaths) = _tree(none, 0);
        vm.prank(sequencer);
        registry.postGenesis(oldRoot);
        // New tree changes {0,1,2} and also 7; the proof only lists {0,1,2}.
        uint256[] memory actual = _changeSet(4);
        actual[3] = 7;
        (bytes32 newRoot, bytes32[][] memory newPaths) = _tree(actual, 65e16);
        uint256[] memory listed = _changeSet(3);
        EpochDiffRegistry.DiffProof memory d;
        d.oldRoot = oldRoot;
        d.newRoot = newRoot;
        d.indices = listed;
        d.oldLeaves = new bytes32[](3);
        d.newLeaves = new bytes32[](3);
        for (uint256 i = 0; i < 3; ++i) {
            d.oldLeaves[i] = _leaf(listed[i], _norm(listed[i]));
            d.newLeaves[i] = _leaf(listed[i], 65e16);
        }
        d.oldPathFlat = _flat(oldPaths, listed);
        d.newPathFlat = _flat(newPaths, listed);
        require(!_tryTransition(d), "unlisted change accepted");
        require(registry.latestEpoch() == 0, "epoch advanced");
    }

    function test_rejects51Changes() public {
        uint256[] memory none = new uint256[](0);
        (bytes32 oldRoot, bytes32[][] memory oldPaths) = _tree(none, 0);
        vm.prank(sequencer);
        registry.postGenesis(oldRoot);
        uint256[] memory changed = _changeSet(51);
        EpochDiffRegistry.DiffProof memory d = _diffFor(changed, 65e16, oldRoot, oldPaths);
        // Build the 51-entry proof only to test the bound; verifyDiff also caps it.
        require(!_tryTransition(d), "51 changes accepted");
        require(registry.latestEpoch() == 0, "epoch advanced");
    }

    function test_rejectsOldRootMismatchAndNonSequencer() public {
        uint256[] memory none = new uint256[](0);
        (bytes32 oldRoot, bytes32[][] memory oldPaths) = _tree(none, 0);
        vm.prank(sequencer);
        registry.postGenesis(oldRoot);
        uint256[] memory changed = _changeSet(1);
        EpochDiffRegistry.DiffProof memory d = _diffFor(changed, 65e16, oldRoot, oldPaths);
        d.oldRoot = bytes32(uint256(oldRoot) ^ 1);
        require(!_tryTransition(d), "wrong old root accepted");
        d.oldRoot = oldRoot;
        vm.prank(address(0xBAD));
        (bool ok,) = address(registry).call(abi.encodeCall(EpochDiffRegistry.transition, (d)));
        require(!ok, "non-sequencer accepted");
    }

    function test_zeroChangeTransition() public {
        uint256[] memory none = new uint256[](0);
        (bytes32 oldRoot, ) = _tree(none, 0);
        vm.prank(sequencer);
        registry.postGenesis(oldRoot);
        EpochDiffRegistry.DiffProof memory d;
        d.oldRoot = oldRoot;
        d.newRoot = oldRoot;
        d.indices = new uint256[](0);
        d.oldLeaves = new bytes32[](0);
        d.newLeaves = new bytes32[](0);
        d.oldPathFlat = new bytes32[](0);
        d.newPathFlat = new bytes32[](0);
        vm.prank(sequencer);
        registry.transition(d);
        require(registry.latestEpoch() == 1, "epoch");
        require(registry.changedEntriesOf(1) == 0, "count");
    }

    function test_gasScalingTransitions() public {
        uint256[] memory none = new uint256[](0);
        (bytes32 oldRoot, bytes32[][] memory oldPaths) = _tree(none, 0);
        uint256[3] memory counts = [uint256(1), 10, 50];
        for (uint256 c = 0; c < counts.length; ++c) {
            uint256 n = counts[c];
            EpochDiffRegistry reg = new EpochDiffRegistry(address(verifier), sequencer);
            vm.prank(sequencer);
            reg.postGenesis(oldRoot);
            uint256[] memory changed = _changeSet(n);
            EpochDiffRegistry.DiffProof memory d = _diffFor(changed, 65e16, oldRoot, oldPaths);
            vm.prank(sequencer);
            uint256 g = gasleft();
            reg.transition(d);
            uint256 gas = g - gasleft();
            require(reg.changedEntriesOf(1) == n, "count");
            emit log_named_uint("changed entries", n);
            emit log_named_uint("transition gas", gas);
        }
    }
}
