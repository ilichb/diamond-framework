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

/// @notice Minimal handler for the T2g invariant profile: deposit, admit
///         (inclusion), slash/eject, re-admit with surcharge, withdraw.
contract OptionAHandler {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;
    uint256 internal constant WAD_PER_UNIT = 1e12;
    uint256 internal constant NORM = 6e17;
    bytes32 internal constant REASON = "t2g-invariant";

    MockERC20 public immutable token;
    AVIPStakeVault public immutable vault;
    InclusionValidatorManager public immutable manager;
    InclusionRegistry public immutable registry;
    address public immutable authority;
    address[] public actors;
    bytes32[][] public proofs;

    uint256 public callsDeposit;
    uint256 public callsWithdraw;
    uint256 public callsAdmit;
    uint256 public callsSlash;
    uint256 public landedDeposit;
    uint256 public landedWithdraw;
    uint256 public landedAdmit;
    uint256 public landedSlash;

    constructor(
        MockERC20 token_,
        AVIPStakeVault vault_,
        InclusionValidatorManager manager_,
        InclusionRegistry registry_,
        address authority_,
        address[] memory actors_,
        bytes32[][] memory proofs_
    ) {
        token = token_;
        vault = vault_;
        manager = manager_;
        registry = registry_;
        authority = authority_;
        actors = actors_;
        proofs = proofs_;
    }

    function _actor(uint256 seed) internal view returns (uint256 i) {
        i = seed % actors.length;
    }

    function _unitsCovering(uint256 wad) internal pure returns (uint256) {
        return (wad + WAD_PER_UNIT - 1) / WAD_PER_UNIT;
    }

    function deposit(uint256 actorSeed, uint96 units) external {
        callsDeposit += 1;
        uint256 i = _actor(actorSeed);
        address a = actors[i];
        uint256 bal = token.balanceOf(a);
        if (bal == 0) return;
        if (units == 0) units = 1;
        if (units > bal) units = uint96(bal);
        vm.prank(a);
        vault.deposit(units);
        landedDeposit += 1;
    }

    function withdraw(uint256 actorSeed, uint96 units) external {
        callsWithdraw += 1;
        uint256 i = _actor(actorSeed);
        address a = actors[i];
        uint256 free = vault.withdrawable(a);
        if (free == 0) return;
        if (units == 0) units = 1;
        if (units > free) units = uint96(free);
        vm.prank(a);
        vault.withdraw(units);
        landedWithdraw += 1;
    }

    function admit(uint256 actorSeed) external {
        callsAdmit += 1;
        uint256 i = _actor(actorSeed);
        address a = actors[i];
        if (manager.isAdmitted(a)) return;

        uint256 required = manager.requiredStakeFor(NORM) + manager.ejectionsOf(a) * manager.EJECTION_SURCHARGE();
        uint256 have = vault.escrowed(a);
        if (have < required) {
            uint256 needUnits = _unitsCovering(required - have);
            if (token.balanceOf(a) < needUnits) return;
            vm.prank(a);
            vault.deposit(needUnits);
            landedDeposit += 1;
            if (vault.escrowed(a) < required) return;
        }

        vm.prank(a);
        try manager.admit(a, required, NORM, abi.encode(proofs[i])) {
            landedAdmit += 1;
        } catch {}
    }

    function slash(uint256 actorSeed) external {
        callsSlash += 1;
        uint256 i = _actor(actorSeed);
        address a = actors[i];
        if (!manager.isAdmitted(a) || manager.stakeOf(a) == 0) return;
        vm.prank(authority);
        manager.slash(a, REASON);
        landedSlash += 1;
    }
}

contract OptionAInvariantsTest {
    event log_named_uint(string key, uint256 val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;
    uint256 internal constant WAD_PER_UNIT = 1e12;
    uint256 internal constant NORM = 6e17;
    uint256 internal constant N_ACTORS = 3;

    MockERC20 internal token;
    MockFundSink internal sink;
    AVIPStakeVault internal vault;
    InclusionRegistry internal registry;
    InclusionValidatorManager internal manager;
    OptionAHandler internal handler;
    address internal authority = address(0xA11CE);
    address[] internal actors;
    bytes32[][] internal proofs;

    function setUp() public {
        token = new MockERC20("Mock", 6);
        sink = new MockFundSink();
        vault = new AVIPStakeVault(address(token), address(sink), WAD_PER_UNIT);
        registry = new InclusionRegistry();
        manager = new InclusionValidatorManager(address(registry), authority, address(vault));

        bytes32 root = _buildTreeAndProofs();
        registry.postRoot(0, root);

        for (uint256 i = 0; i < N_ACTORS; ++i) {
            address a = address(uint160(0x1000 + i));
            actors.push(a);
            token.mint(a, 5_000_000); // 5 tokens, enough for deposits + surcharge
            vm.prank(a);
            token.approve(address(vault), type(uint256).max);
        }
        handler = new OptionAHandler(token, vault, manager, registry, authority, actors, proofs);
        emit log_named_uint("invariant actors", N_ACTORS);
        emit log_named_uint("invariant N_TREEE", N_TREE);
    }

    function _buildTreeAndProofs() internal returns (bytes32 root_) {
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            address v = address(uint160(0x1000 + i));
            uint256 norm = i < N_ACTORS ? NORM : 6e17;
            bytes32 leaf = keccak256(abi.encode(uint256(0), v, norm));
            level[i] = keccak256(abi.encodePacked(leaf));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) {
            level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        }
        proofs = new bytes32[][](N_ACTORS);
        for (uint256 j = 0; j < N_ACTORS; ++j) proofs[j] = new bytes32[](9);
        uint256[3] memory pos = [uint256(0), 1, 2];
        uint256 len = N_TREE;
        uint256 depth = 0;
        while (len > 1) {
            for (uint256 j = 0; j < N_ACTORS; ++j) {
                proofs[j][depth] = level[pos[j] ^ 1];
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
        return level[0];
    }

    function targetContracts() public view returns (address[] memory targets) {
        targets = new address[](1);
        targets[0] = address(handler);
    }

    /// @notice THE invariant requested for T2g: an admitted validator is backed
    ///         by escrow, and its stake meets the recorded requirement.
    function invariant_everyValidatorIsBacked() public view {
        for (uint256 i = 0; i < actors.length; ++i) {
            address a = actors[i];
            if (manager.isAdmitted(a)) {
                require(vault.escrowed(a) >= manager.stakeOf(a), "escrowed < stake");
                require(vault.isBacked(a), "vault.isBacked false");
                require(manager.stakeOf(a) >= manager.requiredStake(a), "stake < requirement");
            }
        }
    }

    function invariant_unadmittedHasNoStake() public view {
        for (uint256 i = 0; i < actors.length; ++i) {
            address a = actors[i];
            if (!manager.isAdmitted(a)) require(manager.stakeOf(a) == 0, "unadmitted stake");
        }
    }

    function invariant_requirementIncludesHistory() public view {
        for (uint256 i = 0; i < actors.length; ++i) {
            address a = actors[i];
            if (manager.isAdmitted(a)) {
                uint256 base = manager.requiredStakeFor(NORM);
                uint256 surcharge = manager.ejectionsOf(a) * manager.EJECTION_SURCHARGE();
                require(manager.requiredStake(a) == base + surcharge, "requirement != base + surcharge");
            }
        }
    }

    function invariant_vaultSolvency() public view {
        require(vault.escrowed(address(vault)) == 0, "vault escrowed itself");
        // Conservation: the sum of actor escrow *units* cannot exceed the token
        // balance the vault holds (the balance is in 6-decimal base units, while
        // escrowed() is WAD; compare in units).
        uint256 sumUnits;
        for (uint256 i = 0; i < actors.length; ++i) sumUnits += vault.escrowedUnits(actors[i]);
        require(sumUnits <= token.balanceOf(address(vault)), "sum escrowed units > vault balance");
    }

    /// @notice Explicit sequence to prove the handler actually reaches the deep
    ///         path (admit -> slash -> re-admit with surcharge) before/alongside
    ///         fuzzing. The invariant fuzzer explores orderings; this checks the
    ///         specific state the task asks about.
    function test_deepSequenceReachability() public {
        vm.prank(actors[0]);
        handler.deposit(0, 800_000);
        handler.admit(0);
        require(manager.isAdmitted(actors[0]), "admit");
        handler.slash(0);
        require(!manager.isAdmitted(actors[0]), "eject");
        require(manager.ejectionsOf(actors[0]) == 1, "ejection");
        vm.prank(actors[0]);
        handler.deposit(0, 200_000);
        handler.admit(0);
        require(manager.isAdmitted(actors[0]), "re-admit");
        require(vault.isBacked(actors[0]), "backed");
        require(manager.requiredStake(actors[0]) == manager.requiredStakeFor(NORM) + manager.EJECTION_SURCHARGE(), "surcharge");
    }
}
