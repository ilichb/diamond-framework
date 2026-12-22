// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MerkleDiffFrontier} from "../src/MerkleDiffFrontier.sol";
import {AgeAwareFrontierRegistry} from "../src/AgeAwareFrontierRegistry.sol";

interface Vm {
    function prank(address sender) external;
}

contract P21AgeTest {
    event log_named_uint(string key, uint256 val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;
    uint256 internal constant MAX_AGE = 2;

    MerkleDiffFrontier internal verifier;
    AgeAwareFrontierRegistry internal registry;
    address internal sequencer = address(0x5E0);
    address[] internal validators;

    function setUp() public {
        verifier = new MerkleDiffFrontier();
        registry = new AgeAwareFrontierRegistry(address(verifier), sequencer, MAX_AGE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) validators.push(address(uint160(0x1000 + i)));
    }

    function _baseNorms() internal pure returns (uint256[] memory norms) {
        norms = new uint256[](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) norms[i] = 6e17;
    }

    function _levels(uint256[] memory norms) internal pure returns (bytes32[][] memory levels) {
        levels = new bytes32[][](10);
        levels[0] = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            address v = address(uint160(0x1000 + i));
            levels[0][i] = keccak256(abi.encodePacked(keccak256(abi.encodePacked(v, norms[i]))));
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

    function _proof(
        bytes32[][] memory oldLevels,
        bytes32[][] memory newLevels,
        uint256[] memory normsOld,
        uint256[] memory normsNew,
        uint256[] memory changed
    ) internal pure returns (AgeAwareFrontierRegistry.FrontierProof memory d) {
        d.oldRoot = oldLevels[9][0];
        d.newRoot = newLevels[9][0];
        d.indices = changed;
        d.oldLeaves = new bytes32[](changed.length);
        d.newLeaves = new bytes32[](changed.length);
        for (uint256 i = 0; i < changed.length; ++i) {
            address v = address(uint160(0x1000 + changed[i]));
            d.oldLeaves[i] = keccak256(abi.encodePacked(v, normsOld[changed[i]]));
            d.newLeaves[i] = keccak256(abi.encodePacked(v, normsNew[changed[i]]));
        }
        d.boundary = _boundary(oldLevels, changed);
    }

    function _changeOnly(uint256 index, uint256 newNorm, uint256[] memory currentNorms)
        internal
        pure
        returns (uint256[] memory next)
    {
        next = new uint256[](currentNorms.length);
        for (uint256 i = 0; i < currentNorms.length; ++i) next[i] = currentNorms[i];
        next[index] = newNorm;
    }

    function _one(uint256 x) internal pure returns (uint256[] memory a) {
        a = new uint256[](1);
        a[0] = x;
    }

    function test_ageExpiresUnchangedLeaf() public {
        uint256[] memory norms = _baseNorms();
        bytes32[][] memory levels = _levels(norms);
        vm.prank(sequencer);
        registry.postGenesis(levels[9][0], validators);
        require(registry.isFresh(validators[0]) && registry.isFresh(validators[1]), "genesis fresh");

        // Epoch 1, 2, 3: only validator 0 changes each epoch; validator 1 is untouched.
        for (uint256 e = 1; e <= 3; ++e) {
            uint256[] memory next = _changeOnly(0, 6e17 + e * 5e16, norms);
            bytes32[][] memory newLevels = _levels(next);
            AgeAwareFrontierRegistry.FrontierProof memory d =
                _proof(levels, newLevels, norms, next, _one(0));
            vm.prank(sequencer);
            registry.transition(d);
            norms = next;
            levels = newLevels;
            if (e == 2) {
                require(registry.isFresh(validators[1]), "age 2 should still be fresh");
            }
        }
        require(registry.lastChangedEpoch(validators[0]) == 3, "v0 refreshed");
        require(registry.lastChangedEpoch(validators[1]) == 0, "v1 untouched");
        require(registry.ageOf(validators[1]) == 3, "v1 age");
        require(!registry.isFresh(validators[1]), "unchanged leaf should expire at age 3 > 2");
        require(registry.isFresh(validators[0]), "changed leaf should be fresh");
    }

    function test_zeroChangeCannotRefresh() public {
        uint256[] memory norms = _baseNorms();
        bytes32[][] memory levels = _levels(norms);
        vm.prank(sequencer);
        registry.postGenesis(levels[9][0], validators);
        // Three zero-change transitions advance the epoch without refreshing any leaf.
        for (uint256 e = 0; e < 3; ++e) {
            AgeAwareFrontierRegistry.FrontierProof memory d;
            d.oldRoot = levels[9][0];
            d.newRoot = levels[9][0];
            d.indices = new uint256[](0);
            d.oldLeaves = new bytes32[](0);
            d.newLeaves = new bytes32[](0);
            d.boundary = new bytes32[](0);
            vm.prank(sequencer);
            registry.transition(d);
        }
        require(registry.latestEpoch() == 3, "epoch");
        require(registry.lastChangedEpoch(validators[0]) == 0, "zero-change refreshed");
        require(!registry.isFresh(validators[0]), "zero-change should not keep leaf fresh");
    }

    function test_unknownValidatorNotFresh() public view {
        require(!registry.isFresh(address(0xDEAD)), "unknown fresh");
        require(registry.ageOf(address(0xDEAD)) == type(uint256).max, "unknown age");
    }

    function test_gasTransitionWithAgeUpdates() public {
        uint256[] memory norms = _baseNorms();
        bytes32[][] memory oldLevels = _levels(norms);
        vm.prank(sequencer);
        registry.postGenesis(oldLevels[9][0], validators);

        uint256[3] memory counts = [uint256(1), 10, 50];
        for (uint256 c = 0; c < counts.length; ++c) {
            uint256 n = counts[c];
            uint256[] memory next = new uint256[](N_ENTRIES);
            for (uint256 i = 0; i < N_ENTRIES; ++i) next[i] = norms[i];
            uint256[] memory changed = new uint256[](n);
            for (uint256 i = 0; i < n; ++i) {
                changed[i] = i;
                next[i] = norms[i] + 1e16;
            }
            bytes32[][] memory newLevels = _levels(next);
            AgeAwareFrontierRegistry.FrontierProof memory d = _proof(oldLevels, newLevels, norms, next, changed);
            vm.prank(sequencer);
            uint256 g = gasleft();
            registry.transition(d);
            uint256 gas = g - gasleft();
            require(registry.isFresh(validators[0]), "fresh");
            emit log_named_uint("changed count", n);
            emit log_named_uint("age transition gas", gas);
            norms = next;
            oldLevels = newLevels;
        }
    }
}
