// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MerkleDiffFrontier} from "../src/MerkleDiffFrontier.sol";
import {AgeAwareFrontierRegistry} from "../src/AgeAwareFrontierRegistry.sol";
import {AgeAwareInclusionManager} from "../src/AgeAwareInclusionManager.sol";
import {AVIPStakeVault} from "@diamond/integrations/avalanche/contracts/AVIPStakeVault.sol";
import {MockERC20} from "@diamond/integrations/avalanche/test/mocks/MockERC20.sol";
import {MockFundSink} from "@diamond/integrations/avalanche/test/mocks/MockFundSink.sol";

interface Vm {
    function prank(address sender) external;
}

contract P21ManagerTest {
    event log_named_uint(string key, uint256 val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;
    uint256 internal constant MAX_AGE = 2;
    uint256 internal constant WAD_PER_UNIT = 1e12;

    MockERC20 internal token;
    MockFundSink internal sink;
    AVIPStakeVault internal vault;
    MerkleDiffFrontier internal verifier;
    AgeAwareFrontierRegistry internal registry;
    AgeAwareInclusionManager internal manager;
    address internal slashAuthority = address(0xA11CE);
    address[] internal validators;

    function setUp() public {
        token = new MockERC20("Mock", 6);
        sink = new MockFundSink();
        vault = new AVIPStakeVault(address(token), address(sink), WAD_PER_UNIT);
        verifier = new MerkleDiffFrontier();
        registry = new AgeAwareFrontierRegistry(address(verifier), address(this), MAX_AGE);
        manager = new AgeAwareInclusionManager(address(registry), slashAuthority, address(vault));
        for (uint256 i = 0; i < N_ENTRIES; ++i) validators.push(address(uint160(0x1000 + i)));
        (bytes32[][] memory levels, ) = _levels(_baseNorms());
        registry.postGenesis(levels[9][0], validators);
    }

    function _baseNorms() internal pure returns (uint256[] memory norms) {
        norms = new uint256[](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) norms[i] = 6e17;
    }

    function _levels(uint256[] memory norms)
        internal
        pure
        returns (bytes32[][] memory levels, bytes32[9][] memory paths)
    {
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
        paths = new bytes32[9][](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            for (uint256 level = 0; level < 9; ++level) {
                paths[i][level] = levels[level][(i >> level) ^ 1];
            }
        }
    }

    function _pathFor(bytes32[9][] memory paths, uint256 i) internal pure returns (bytes32[] memory out) {
        out = new bytes32[](9);
        for (uint256 level = 0; level < 9; ++level) out[level] = paths[i][level];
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

    function _changeProof(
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

    function _depositFor(address v, uint256 wad) internal {
        uint256 units = (wad + WAD_PER_UNIT - 1) / WAD_PER_UNIT;
        token.mint(v, units);
        vm.prank(v);
        token.approve(address(vault), units);
        vm.prank(v);
        vault.deposit(units);
    }

    function _tryAdmit(address v, uint256 stake, uint256 norm, bytes32[] memory path)
        internal
        returns (bool ok)
    {
        vm.prank(v);
        (ok,) = address(manager).call(
            abi.encodeCall(AgeAwareInclusionManager.admit, (v, stake, norm, abi.encode(path)))
        );
    }

    function test_freshAdmissionThroughVault() public {
        address v = validators[0];
        uint256 required = manager.requiredStakeFor(6e17);
        _depositFor(v, required);
        (bytes32[][] memory levels, bytes32[9][] memory paths) = _levels(_baseNorms());
        require(levels[9][0] == registry.rootOf(0), "root");
        vm.prank(v);
        uint256 g = gasleft();
        manager.admit(v, required, 6e17, abi.encode(_pathFor(paths, 0)));
        uint256 gas = g - gasleft();
        require(manager.isAdmitted(v), "not admitted");
        require(vault.isBacked(v), "not backed");
        emit log_named_uint("fresh admission gas (P-21 gate, vault)", gas);
    }

    function test_staleRejectedThenChangedAccepted() public {
        address v = validators[0];
        uint256 required = manager.requiredStakeFor(6e17);
        _depositFor(v, required);
        uint256[] memory norms = _baseNorms();
        (bytes32[][] memory levels, ) = _levels(norms);

        // Advance three zero-change epochs: leaf age 3 > maxAge 2, stale.
        for (uint256 e = 0; e < 3; ++e) {
            AgeAwareFrontierRegistry.FrontierProof memory d;
            d.oldRoot = levels[9][0];
            d.newRoot = levels[9][0];
            d.indices = new uint256[](0);
            d.oldLeaves = new bytes32[](0);
            d.newLeaves = new bytes32[](0);
            d.boundary = new bytes32[](0);
            registry.transition(d);
        }
        require(!registry.isFresh(v), "should be stale");
        (bytes32[][] memory levelsStale, bytes32[9][] memory pathsStale) = _levels(norms);
        require(!_tryAdmit(v, required, 6e17, _pathFor(pathsStale, 0)), "stale leaf admitted");

        // Epoch 4: validator 0 changes its leaf; age resets; admission succeeds.
        uint256[] memory next = new uint256[](N_ENTRIES);
        for (uint256 i = 0; i < N_ENTRIES; ++i) next[i] = norms[i];
        next[0] = 65e16;
        uint256[] memory changed = new uint256[](1);
        changed[0] = 0;
        (bytes32[][] memory newLevels, bytes32[9][] memory newPaths) = _levels(next);
        AgeAwareFrontierRegistry.FrontierProof memory d = _changeProof(levelsStale, newLevels, norms, next, changed);
        registry.transition(d);
        require(registry.isFresh(v), "changed leaf should be fresh");
        require(_tryAdmit(v, required, 65e16, _pathFor(newPaths, 0)), "fresh changed leaf not admitted");
        require(manager.isAdmitted(v), "not admitted");
        require(vault.isBacked(v), "not backed");
    }

    function test_admittedNotEjectedByAge() public {
        address v = validators[0];
        uint256 required = manager.requiredStakeFor(6e17);
        _depositFor(v, required);
        (, bytes32[9][] memory paths) = _levels(_baseNorms());
        vm.prank(v);
        manager.admit(v, required, 6e17, abi.encode(_pathFor(paths, 0)));
        require(manager.isAdmitted(v), "admit");
        (bytes32[][] memory levels, ) = _levels(_baseNorms());
        for (uint256 e = 0; e < 3; ++e) {
            AgeAwareFrontierRegistry.FrontierProof memory d;
            d.oldRoot = levels[9][0];
            d.newRoot = levels[9][0];
            d.indices = new uint256[](0);
            d.oldLeaves = new bytes32[](0);
            d.newLeaves = new bytes32[](0);
            d.boundary = new bytes32[](0);
            registry.transition(d);
        }
        require(!registry.isFresh(v), "stale");
        // Encoded gap: the age rule does not eject an already admitted validator.
        require(manager.isAdmitted(v), "already admitted was ejected");
    }
}
