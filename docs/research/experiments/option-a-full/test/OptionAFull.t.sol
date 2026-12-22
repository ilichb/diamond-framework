// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {InclusionRegistry} from "../src/InclusionRegistry.sol";
import {InclusionValidatorManager} from "../src/InclusionValidatorManager.sol";
import {AVIPStakeVault} from "@diamond/integrations/avalanche/contracts/AVIPStakeVault.sol";
import {MockERC20} from "@diamond/integrations/avalanche/test/mocks/MockERC20.sol";
import {MockFundSink} from "@diamond/integrations/avalanche/test/mocks/MockFundSink.sol";

interface Vm {
    function prank(address sender) external;
}

contract OptionAFullTest {
    event log_named_uint(string key, uint256 val);
    event log_named_address(string key, address val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;
    uint256 internal constant WAD_PER_UNIT = 1e12; // 6-decimal token
    uint256 internal constant EPOCH = 0;

    MockERC20 internal token;
    MockFundSink internal sink;
    AVIPStakeVault internal vault;
    InclusionRegistry internal registry;
    InclusionValidatorManager internal manager;
    address internal slashAuthority = address(0xA11CE);

    bytes32 internal root0;
    bytes32[] internal p0;
    bytes32[] internal p1;
    bytes32[] internal p2;
    bytes32[] internal p499;

    function setUp() public {
        token = new MockERC20("Mock", 6);
        sink = new MockFundSink();
        vault = new AVIPStakeVault(address(token), address(sink), WAD_PER_UNIT);
        registry = new InclusionRegistry();
        manager = new InclusionValidatorManager(address(registry), slashAuthority, address(vault));

        (root0, p0, p1, p2, p499) = _buildTree(EPOCH);
        registry.postRoot(EPOCH, root0);
    }

    // ---------------------------------------------------------------- tree

    function _norm(uint256 i) internal pure returns (uint256) {
        if (i == 1) return 5e17; // exact Theta_r boundary
        if (i == 2) return 7e17;
        if (i == 499) return 4e17; // below threshold
        return 6e17;
    }

    /// @dev Epoch 1 changes validator 2's norm; unchanged leaves keep the same
    ///      leaf hash, so only one entry changes (P-12/freshness).
    function _normAt(uint256 epoch, uint256 i) internal pure returns (uint256) {
        if (epoch == 1 && i == 2) return 75e16;
        return _norm(i);
    }

    function _buildTree(uint256 epoch)
        internal
        pure
        returns (bytes32 root_, bytes32[] memory q0, bytes32[] memory q1, bytes32[] memory q2, bytes32[] memory q499)
    {
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            address v = address(uint160(0x1000 + i));
            bytes32 leaf = keccak256(abi.encodePacked(v, _normAt(epoch, i)));
            level[i] = keccak256(abi.encodePacked(leaf));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) {
            level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        }
        bytes32[][] memory ps = new bytes32[][](4);
        uint256[4] memory pos = [uint256(0), 1, 2, 499];
        for (uint256 j = 0; j < 4; ++j) ps[j] = new bytes32[](9);
        uint256 len = N_TREE;
        uint256 depth = 0;
        while (len > 1) {
            for (uint256 j = 0; j < 4; ++j) {
                ps[j][depth] = level[pos[j] ^ 1];
                pos[j] >>= 1;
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
        root_ = level[0];
        q0 = ps[0];
        q1 = ps[1];
        q2 = ps[2];
        q499 = ps[3];
    }

    function _v(uint256 i) internal pure returns (address) {
        return address(uint160(0x1000 + i));
    }

    // --------------------------------------------------------------- helpers

    function _unitsCovering(uint256 wad) internal pure returns (uint256) {
        return (wad + WAD_PER_UNIT - 1) / WAD_PER_UNIT;
    }

    function _deposit(address who, uint256 units) internal {
        token.mint(who, units);
        vm.prank(who);
        token.approve(address(vault), units);
        vm.prank(who);
        vault.deposit(units);
    }

    function _depositFor(address who, uint256 wad) internal {
        _deposit(who, _unitsCovering(wad));
    }

    function _admit(address who, uint256 stake, uint256 norm, bytes32[] memory proof) internal {
        vm.prank(who);
        manager.admit(who, stake, norm, abi.encode(proof));
    }

    function _tryAdmit(address who, uint256 stake, uint256 norm, bytes32[] memory proof)
        internal
        returns (bool ok)
    {
        vm.prank(who);
        (ok,) = address(manager).call(
            abi.encodeCall(InclusionValidatorManager.admit, (who, stake, norm, abi.encode(proof)))
        );
    }

    // ----------------------------------------------------------------- tests

    function test_admitWithVaultAndGas() public {
        address v0 = _v(0);
        uint256 required0 = manager.requiredStakeFor(6e17);
        uint256 depositBefore = gasleft();
        _depositFor(v0, required0);
        uint256 depositGas = depositBefore - gasleft();

        vm.prank(v0);
        uint256 g0 = gasleft();
        manager.admit(v0, required0, 6e17, abi.encode(p0));
        uint256 admitColdGas = g0 - gasleft();

        require(manager.isAdmitted(v0), "not admitted");
        require(manager.stakeOf(v0) == required0, "stake");
        require(manager.requiredStake(v0) == required0, "required");
        require(vault.isBacked(v0), "not backed");
        require(vault.escrowed(v0) >= manager.stakeOf(v0), "escrow < stake");

        // Second validator in the same transaction: warm common slots (root,
        // latestEpoch) and warm vault/manager accounts.
        address v1 = _v(1);
        uint256 required1 = manager.requiredStakeFor(5e17);
        _depositFor(v1, required1);
        vm.prank(v1);
        uint256 g1 = gasleft();
        manager.admit(v1, required1, 5e17, abi.encode(p1));
        uint256 admitWarmGas = g1 - gasleft();
        require(vault.isBacked(v1), "v1 not backed");

        emit log_named_uint("deposit gas (vault)", depositGas);
        emit log_named_uint("admit cold gas (inclusion, vault, surcharge, full manager)", admitColdGas);
        emit log_named_uint("admit warm gas (second validator)", admitWarmGas);
        emit log_named_uint("required stake at norm=0.6", required0);
    }

    function test_boundaryThetaAccepted() public {
        address v = _v(1);
        uint256 required = manager.requiredStakeFor(5e17);
        _depositFor(v, required);
        _admit(v, required, 5e17, p1);
        require(manager.isAdmitted(v), "boundary not admitted");
        require(vault.isBacked(v), "boundary not backed");
    }

    function test_rejectsBelowThreshold() public {
        address v = _v(499);
        _depositFor(v, 1e18);
        require(!_tryAdmit(v, 1e18, 4e17, p499), "below threshold accepted");
    }

    function test_rejectsNormWad() public {
        address v = _v(0);
        _depositFor(v, 1e18);
        require(!_tryAdmit(v, 1e18, 1e18, p0), "WAD norm accepted");
    }

    function test_rejectsTamperedProof() public {
        address v = _v(0);
        _depositFor(v, 1e18);
        bytes32[] memory bad = new bytes32[](9);
        for (uint256 i = 0; i < 9; ++i) bad[i] = p0[i];
        bad[0] = bad[0] ^ bytes32(uint256(1));
        require(!_tryAdmit(v, 1e18, 6e17, bad), "tampered proof accepted");
    }

    function test_rejectsWrongValidatorProof() public {
        address v = _v(1);
        _depositFor(v, 1e18);
        // p0 is the path for validator 0 under the same root; leaf mismatch.
        require(!_tryAdmit(v, 1e18, 5e17, p0), "wrong-validator proof accepted");
    }

    function test_rejectsReplay() public {
        address v = _v(0);
        uint256 required = manager.requiredStakeFor(6e17);
        _depositFor(v, required);
        _admit(v, required, 6e17, p0);
        require(!_tryAdmit(v, required, 6e17, p0), "replay accepted");
    }

    function test_rejectsEpochReplay() public {
        // Post epoch 1's root; validator 2's norm changed (7e17 -> 7.5e17), so
        // the epoch-0 proof for validator 2 must not admit at epoch 1.
        (, , bytes32[] memory q2, , ) = _buildTree(1);
        registry.postRoot(1, _rootAt(1, q2));
        address v = _v(2);
        _depositFor(v, 1e18);
        require(!_tryAdmit(v, 1e18, 7e17, q2), "epoch-0 proof accepted at epoch 1");
    }

    function _rootAt(uint256 epoch, bytes32[] memory) internal pure returns (bytes32) {
        // Build the epoch-1 root from the same tree convention, independent of q2.
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            address v = address(uint160(0x1000 + i));
            bytes32 leaf = keccak256(abi.encodePacked(v, _normAt(epoch, i)));
            level[i] = keccak256(abi.encodePacked(leaf));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) {
            level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        }
        uint256 len = N_TREE;
        while (len > 1) {
            uint256 nextLen = len / 2;
            for (uint256 i = 0; i < nextLen; ++i) {
                bytes32 a = level[2 * i];
                bytes32 b = level[2 * i + 1];
                level[i] = a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
            }
            len = nextLen;
        }
        return level[0];
    }

    function test_rejectsUnderfunded() public {
        address v = _v(0);
        uint256 required = manager.requiredStakeFor(6e17);
        // Declares the required stake but escrows less: FinancialStakeNotBacked.
        _deposit(v, _unitsCovering(required) - 1);
        require(!_tryAdmit(v, required, 6e17, p0), "unbacked declaration accepted");
        // Declares less than required: InsufficientFinancialStake.
        require(!_tryAdmit(v, required - 1, 6e17, p0), "underfunded declaration accepted");
    }

    function test_surchargeAndReadmission() public {
        address v = _v(0);
        uint256 req0 = manager.requiredStakeFor(6e17);
        _depositFor(v, req0);
        _admit(v, req0, 6e17, p0);
        require(manager.isAdmitted(v), "not admitted");

        vm.prank(slashAuthority);
        manager.slash(v, keccak256("T2g fraud"));
        require(!manager.isAdmitted(v), "still admitted after slash");
        require(manager.ejectionsOf(v) == 1, "ejection count");
        require(manager.stakeOf(v) == 0, "stake after slash");
        require(vault.escrowed(v) == 0, "escrow after slash");

        // Re-admission: S_f*(0.6) + 1 * kappa = 0.7 + 0.1 = 0.8 WAD. The
        // manager keeps `requiredStake(v)` at the previous admission's record
        // after a slash; the next `admit` prices the requirement from
        // `requiredStakeFor(norm) + ejectionsOf(v) * kappa` (M9c).
        uint256 req1 = manager.requiredStakeFor(6e17) + manager.EJECTION_SURCHARGE();
        require(req1 == req0 + manager.EJECTION_SURCHARGE(), "surcharge not in requirement");
        _depositFor(v, req1);
        vm.prank(v);
        uint256 g = gasleft();
        manager.admit(v, req1, 6e17, abi.encode(p0));
        uint256 readmitGas = g - gasleft();
        require(manager.isAdmitted(v), "not re-admitted");
        require(manager.ejectionsOf(v) == 1, "ejections reset");
        require(manager.requiredStake(v) == req1, "new requirement");
        require(vault.isBacked(v), "re-admission not backed");
        emit log_named_uint("re-admission gas (surcharge + vault)", readmitGas);
        emit log_named_uint("re-admission required stake", req1);
    }

    function test_sameRootServesAdmissionAndFraud() public view {
        address v = _v(0);
        bytes32 leaf = registry.leafFor(v, 6e17);
        require(registry.rootOf(EPOCH) == root0, "root slot");
        require(registry.verifyEntry(root0, leaf, p0), "fraud path rejects leaf");
        require(registry.verifyEntry(root0, leaf, p0) == manager.registry().verifyEntry(root0, leaf, p0), "root mismatch");
        require(registry.latestEpoch() == EPOCH, "latest epoch");
    }
}
