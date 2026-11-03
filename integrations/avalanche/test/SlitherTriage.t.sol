// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {AVIPMessageEndpoint} from "../contracts/AVIPMessageEndpoint.sol";
import {AVIPRegistry} from "../contracts/AVIPRegistry.sol";
import {AVIPStakeVault} from "../contracts/AVIPStakeVault.sol";
import {AVIPValidatorManager} from "../contracts/AVIPValidatorManager.sol";
import {Bn254} from "../contracts/verifiers/Bn254.sol";
import {Groth16Verifier} from "../contracts/verifiers/Groth16Verifier.sol";
import {
    ITeleporterMessenger,
    TeleporterMessageInput
} from "../contracts/interfaces/ITeleporterMessenger.sol";
import {AttackToken} from "./mocks/AttackToken.sol";
import {MockFundSink} from "./mocks/MockFundSink.sol";
import {MockThresholdVerifier} from "./mocks/MockThresholdVerifier.sol";

/// WHAT IS TESTED
/// --------------
/// The eight Medium/High findings of §2.2 of
/// `docs/audit/static-analysis-findings.md` (`R6-37`), one test per claim, run
/// against the **real** `AVIPStakeVault`, the **real** `AVIPValidatorManager` and
/// the **real** `AVIPRegistry`: nothing here replaces the contract under triage
/// with a double. The double is the *adversary* — `AttackToken`, whose hook fires
/// between the balance write and the return and can burn a balance while it is
/// inside — and the vault is the accused.
///
/// 1. `reentrancy-balance` on `_transferOut` (High). Claim asserted: a token that
///    re-enters `withdraw` from inside the transfer cannot be paid twice, because
///    the escrow is written before the first external call.
/// 2. `reentrancy-balance` on `_pullTo` (High). Three claims, asserted
///    separately: (a) a re-entrant `deposit` from inside `transferFrom` is caught
///    by the balance-delta check (`InexactTransfer`) and the whole deposit rolls
///    back; (b) the *residual* — a token that re-enters and then burns from the
///    vault makes the delta exact again, and then `totalEscrowedUnits` can exceed
///    `heldUnits`. That one is real and is recorded as such: it needs a hostile
///    token, it cannot reach anybody else's escrow, and it is a deployment-time
///    property (the vault's token is fixed in the constructor); (c) a re-entrant
///    `payFee`/`debit` is refused, because the caller is the token and neither
///    door opens for it.
/// 3. `reentrancy-no-eth` on `AVIPMessageEndpoint._send` (Medium). Claim
///    asserted: the per-destination nonce is consumed *before* the messenger is
///    called, so a `sendCrossChainMessage` that re-enters `_send` gets a
///    different nonce instead of a repeated one, and a messenger that reverts
///    rolls the counter back instead of leaking the value.
/// 4-7. `uninitialized-local` on the zero-initialized `pairs`/`n` of `verify` and
///    `_wellFormed` (Medium ×4). Claim asserted: `n` starts at 0 in both
///    functions and every pair is pushed, by choosing a key and a proof whose
///    product is one **only** if all four pairs of `verify` are counted, and an
///    `ic` long enough to flush the four-pair batch twice with an off-curve point
///    in each batch.
/// 8. `unused-return` on `_accepted` (Medium). Claim asserted: the discarded
///    boolean is the *proving* value of the pairing, and a well-formed key has no
///    reason to make it one, so a constructor that used it would reject keys that
///    are fine — asserted by installing a key whose own product is not one.
///
/// WHAT IS NOT TESTED
/// ------------------
/// - No fix is applied and no `slither-disable` is added: the triage decides,
///   the owner fixes.
/// - The `reentrancy-balance` findings are not asserted to be *unreachable* in
///   general — only that the vault's own accounting survives each attempt. A
///   hostile token can break conservation (test 2b); it cannot take a third
///   party's escrow, and that is the claim.
/// - The Groth16 tests use the Bn254 generators as a key. They say nothing about
///   a real trusted setup, about the circuit, or about a live subnet: the
///   precompiles are the local `revm` ones.
/// - Nothing is asserted about gas.
contract SlitherTriageTest is Test {
    uint256 internal constant THETA_R = 5e17;
    uint256 internal constant SF_AT_THETA_R = 733_333_333_333_333_334;

    /// @dev The scale of the 6-decimal token: `10**(18-6)`.
    uint256 internal constant WAD_PER_UNIT = 1e12;

    /// @dev `F_0*` in base units: `5e16 / 1e12`.
    uint256 internal constant FEE_UNITS = 50_000;

    uint256 internal constant PROOF_A0 = 42;
    uint32 internal constant N = 500;

    bytes32 internal constant REASON_COLLUSION = "collusion";

    AttackToken internal token;
    MockFundSink internal sink;
    AVIPRegistry internal registry;
    AVIPStakeVault internal vault;
    AVIPValidatorManager internal manager;

    address internal sequencer;
    address internal slashAuthority;
    address internal guardian;
    address internal validator;

    bytes32 internal epoch0Root;

    /// @dev The G1 generator, `(1, 2)`.
    uint256[2] internal g1 = [uint256(1), uint256(2)];

    /// @dev The G2 generator in the natural `(c0, c1)` order, as in
    ///      `test/Bn254.t.sol`, so the pairs below are accepted by the precompile.
    uint256[2][2] internal g2 = [
        [
            uint256(10857046999023057135944570762232829481370756359578518086990519993285655852781),
            uint256(11559732032986387107991004021392285783925812861821192530917403151452391805634)
        ],
        [
            uint256(8495653923123431417604973247489272438418190587263600148770280649306958101930),
            uint256(4082367875863433681332203403145435568316851327593401208105741076214120093531)
        ]
    ];

    /// @dev The identity encoding the precompiles use: `(0, 0)`.
    uint256[2] internal identity = [uint256(0), uint256(0)];

    /// @dev A point that is not on `y² = x³ + 3`: `9 ≠ 1 + 3`.
    uint256[2] internal offCurve = [uint256(1), uint256(3)];

    function setUp() public {
        vm.warp(1_700_000_000);
        sequencer = makeAddr("sequencer");
        slashAuthority = makeAddr("slashAuthority");
        guardian = makeAddr("guardian");
        validator = makeAddr("validator");

        // The adversary of §1-§2: a token whose hook runs between the balance
        // write and the return, i.e. the ERC-777-ish position the detector names.
        token = new AttackToken("Attack USD", 6);
        sink = new MockFundSink();

        registry = new AVIPRegistry(
            sequencer,
            address(0),
            guardian,
            keccak256("avalanche-c-chain"),
            keccak256("AVIP/fragment-function/v1")
        );
        epoch0Root = keccak256("tensor");
        vm.prank(sequencer);
        registry.postCommitment(
            0,
            epoch0Root,
            uint256(epoch0Root),
            N,
            keccak256("avalanche-c-chain"),
            keccak256("AVIP/fragment-function/v1")
        );

        // The order is the handshake's: custody first, manager second.
        vault = new AVIPStakeVault(address(token), address(sink), WAD_PER_UNIT);
        manager = new AVIPValidatorManager(address(registry), slashAuthority, address(vault));

        _installAcceptingVerifier();
    }

    // ----------------------------------------------------------------- helpers

    /// @dev M9a's path: the guardian proposes, the delay elapses, anyone commits.
    function _installAcceptingVerifier() internal {
        MockThresholdVerifier mock = new MockThresholdVerifier(
            true, PROOF_A0, _statement(epoch0Root, 0, validator, THETA_R)
        );
        vm.prank(guardian);
        registry.proposeVerifier(address(mock));
        vm.warp(block.timestamp + registry.CHANGE_DELAY());
        registry.executeVerifierChange();
    }

    function _statement(bytes32 root, uint256 epoch, address who, uint256 norm)
        internal
        pure
        returns (bytes memory)
    {
        uint256[] memory statement = new uint256[](4);
        statement[0] = uint256(root);
        statement[1] = epoch;
        statement[2] = uint256(uint160(who));
        statement[3] = norm;
        return abi.encode(statement);
    }

    function _encodeProof() internal pure returns (bytes memory) {
        uint256[2] memory a = [PROOF_A0, uint256(2)];
        uint256[2][2] memory b = [[uint256(3), uint256(4)], [uint256(5), uint256(6)]];
        uint256[2] memory c = [uint256(7), uint256(8)];
        return abi.encode(a, b, c);
    }

    /// @dev Mints `units` to `who` and approves the vault to pull them.
    function _fund(address who, uint256 units) internal {
        token.mint(who, units);
        vm.prank(who);
        token.approve(address(vault), units);
    }

    function _deposit(address who, uint256 units) internal returns (uint256) {
        vm.prank(who);
        return vault.deposit(units);
    }

    function _admit(uint256 declaredWad) internal {
        vm.prank(validator);
        manager.admit(validator, declaredWad, THETA_R, _encodeProof());
    }

    /// @dev The smallest escrow that covers `declaredWad`, rounded up.
    function _unitsCovering(uint256 declaredWad) internal pure returns (uint256) {
        return (declaredWad + WAD_PER_UNIT - 1) / WAD_PER_UNIT;
    }

    // FINDINGS §2.2#1 and §2.2#2 — `reentrancy-balance` on `AVIPStakeVault`.
    //
    // Slither's claim is structural: `withdraw`, `debit` and `payFee` update
    // storage *and then* call the token, and the token can call back. What it
    // cannot see is whether the callback can get anything, and that is what these
    // five tests measure, with the real vault and the real manager in the frame.

    /// §2.2#1: the escrow is written before the transfer, so the inner
    /// `withdraw` finds final state and is refused.
    function test_R6_37_transferOut_aReentrantTransferCannotTakeTheEscrowTwice() public {
        _fund(validator, 1_000);
        _deposit(validator, 1_000);

        token.arm(
            false,
            true,
            address(vault),
            abi.encodeCall(AVIPStakeVault.withdraw, (1_000)),
            address(0),
            0
        );

        vm.prank(validator);
        vault.withdraw(1_000);

        assertEq(token.hookCalls(), 1, "the token did re-enter, once");
        assertFalse(token.lastHookOk(), "the inner withdraw was refused");
        assertEq(vault.escrowedUnits(validator), 0, "paid out once");
        assertEq(vault.heldUnits(), 0, "and the vault holds nothing");
        assertEq(token.balanceOf(validator), 1_000, "the escrow, once");
    }

    /// §2.2#2(a): a callback that *deposits* during the pull is not refused by a
    /// lock — it is refused by the delta. The outer `deposit` asked for 100 and
    /// measured 150, so `InexactTransfer` reverts the whole frame; the token's own
    /// 50 comes back with it. Nothing of the failed attempt survives, which is why
    /// the hook's own counters read zero afterwards: the revert is the evidence.
    function test_R6_37_pullTo_aReentrantDepositIsCaughtByTheDeltaCheck() public {
        _fund(validator, 1_000);
        token.mint(address(token), 50); // the float the token pulls back with
        vm.prank(address(token));
        token.approve(address(vault), 50); // ...and the allowance it needs to pull

        token.arm(
            true, false, address(vault), abi.encodeCall(AVIPStakeVault.deposit, (50)), address(0), 0
        );

        vm.prank(validator);
        vm.expectRevert(abi.encodeWithSelector(AVIPStakeVault.InexactTransfer.selector, 100, 150));
        vault.deposit(100);

        assertEq(vault.escrowedUnits(validator), 0, "the whole deposit rolled back");
        assertEq(vault.totalEscrowedUnits(), 0, "no credit survived");
        assertEq(vault.heldUnits(), 0, "and no token stayed in the vault");
        assertEq(token.balanceOf(validator), 1_000, "the validator still holds all of it");
        assertEq(token.hookCalls(), 0, "the attempt left no trace: it reverted");
    }

    /// §2.2#2(b): the residual, asserted rather than argued. A token that
    /// re-enters *and then burns from the vault* makes the measured delta exact
    /// again, so the outer deposit is credited normally and
    /// `totalEscrowedUnits > heldUnits`. What that does **not** do is reach the
    /// validator's own escrow: it is fully withdrawable afterwards, and the
    /// token's own 50 is the part that cannot be paid out.
    function test_R6_37_pullTo_aCompensatingBurnBreaksConservationOnlyForTheToken() public {
        _fund(validator, 1_000);
        token.mint(address(token), 50);
        vm.prank(address(token));
        token.approve(address(vault), 50);

        // Inside `transferFrom`: deposit 50 for the token itself, then burn 50 out
        // of the vault, so the vault's balance moves by exactly the outer 100.
        token.arm(
            true,
            false,
            address(vault),
            abi.encodeCall(AVIPStakeVault.deposit, (50)),
            address(vault),
            50
        );

        vm.prank(validator);
        vault.deposit(100);

        assertTrue(token.lastHookOk(), "the nested deposit was accepted");
        assertEq(token.hookCalls(), 1, "one callback");
        assertEq(token.totalBurned(), 50, "the token destroyed 50 out of the vault");

        // The ledger now claims more than the vault holds: the residual.
        assertEq(vault.escrowedUnits(validator), 100, "the validator was credited in full");
        assertEq(vault.escrowedUnits(address(token)), 50, "and so was the token");
        assertEq(vault.totalEscrowedUnits(), 150, "150 credited");
        assertEq(vault.heldUnits(), 100, "100 held");
        assertGt(vault.totalEscrowedUnits(), vault.heldUnits(), "the claim exceeds the balance");

        // The third party is untouched: the validator takes its own 100 out.
        vm.prank(validator);
        vault.withdraw(100);
        assertEq(token.balanceOf(validator), 1_000, "the validator is whole");
        assertEq(vault.heldUnits(), 0, "the vault is empty");

        // The token's own 50 is the part that cannot be honoured.
        vm.prank(address(token));
        (bool ok,) = address(vault).call(abi.encodeCall(AVIPStakeVault.withdraw, (50)));
        assertFalse(ok, "the token's credited 50 cannot be withdrawn");
        assertEq(vault.escrowedUnits(address(token)), 50, "and it stays on the books");
    }

    /// §2.2#2(c): the fee hop is a pull to the *sink*, from the payer only. A
    /// callback into `payFee` is the token asking to be charged — it is not
    /// admitted, so the door is shut, and the payer is charged once.
    function test_R6_37_pullTo_aReentrantFeeChargeCannotBePushedOntoAnybodyElse() public {
        uint256 escrowed = _unitsCovering(SF_AT_THETA_R);
        _fund(validator, escrowed + FEE_UNITS);
        _deposit(validator, escrowed);
        _admit(SF_AT_THETA_R);
        uint256 held = vault.heldUnits();

        token.arm(
            true, false, address(vault), abi.encodeCall(AVIPStakeVault.payFee, ()), address(0), 0
        );

        vm.prank(validator);
        vault.payFee();

        assertEq(token.hookCalls(), 1, "the token did re-enter");
        assertFalse(token.lastHookOk(), "and was refused: it is not admitted");
        assertEq(vault.totalFeesPaid(), FEE_UNITS, "charged once");
        assertEq(sink.totalReceived(), FEE_UNITS, "the sink was paid once");
        assertEq(vault.heldUnits(), held, "the escrow was never touched by the fee");
    }

    /// §2.2#1 again, on the slash path: `debit` is manager-only, so a callback
    /// that imitates the manager is refused by `NotManager` and the funds the
    /// manager already took are the only funds that move.
    function test_R6_37_transferOut_aReentrantSlashCannotOpenTheManagersDoor() public {
        uint256 buffer = 1e18;
        uint256 escrowed = _unitsCovering(SF_AT_THETA_R + buffer);
        _fund(validator, escrowed);
        _deposit(validator, escrowed);
        _admit(SF_AT_THETA_R + buffer);
        uint256 debited = (SF_AT_THETA_R + buffer) / WAD_PER_UNIT;

        token.arm(
            false,
            true,
            address(vault),
            abi.encodeCall(AVIPStakeVault.debit, (validator, uint256(1e18), REASON_COLLUSION)),
            address(0),
            0
        );

        vm.prank(slashAuthority);
        manager.slash(validator, REASON_COLLUSION);

        assertEq(token.hookCalls(), 1, "the token did re-enter");
        assertFalse(token.lastHookOk(), "refused: the caller is not the manager");
        assertEq(sink.totalReceived(), debited, "the sink was paid exactly once");
        assertEq(vault.escrowedUnits(validator), escrowed - debited, "escrow moved once");
        assertTrue(vault.isBacked(validator), "and the record still matches the escrow");
    }

    // FINDING §2.2#3 — `reentrancy-no-eth` on `AVIPMessageEndpoint._send`.
    //
    // The structural claim is real: `_send` writes `_nextNonce` and then calls the
    // messenger in a loop. What decides the finding is *when* the write happens,
    // so the tests drive a messenger that re-enters from inside
    // `sendCrossChainMessage` — the same position the real one occupies, where the
    // delivery to the destination happens before the send returns.

    /// §2.2#3: the nonce is consumed before the call, so the re-entrant send takes
    /// the next one. Two messages leave, with two distinct nonces, and the counter
    /// ends at 2 — nothing is reused and nothing is skipped.
    function test_R6_37_send_aReentrantSendGetsAFreshNonceInsteadOfARepeatedOne() public {
        ReenteringMessenger messenger = new ReenteringMessenger();
        EndpointHarness endpoint = _endpoint(address(messenger));

        messenger.arm(address(endpoint), abi.encodeCall(EndpointHarness.send, (1, PAYLOAD)));

        bytes32[] memory ids = endpoint.send(1, PAYLOAD);

        assertEq(messenger.reentryAttempts(), 1, "the messenger did re-enter");
        assertTrue(messenger.lastReentrySucceeded(), "and the inner send went through");
        assertEq(messenger.sends(), 2, "two messages left the endpoint");
        assertEq(messenger.nonceAt(0), 0, "the outer send used nonce 0");
        assertEq(messenger.nonceAt(1), 1, "the re-entrant send used nonce 1, not 0");
        assertEq(endpoint.nextNonce(CHAIN_DESTINATION), 2, "and the counter moved twice");
        assertTrue(ids[0] != bytes32(0), "the outer send got an id");
        assertTrue(messenger.idAt(0) != messenger.idAt(1), "two messages, two ids");
    }

    /// §2.2#3, the other half: because the increment is inside the same frame as
    /// the call, a messenger that reverts leaves the counter where it was. A
    /// nonce is never burned by a message that never left.
    function test_R6_37_send_aMessengerThatRevertsRollsTheNonceBack() public {
        ReenteringMessenger messenger = new ReenteringMessenger();
        EndpointHarness endpoint = _endpoint(address(messenger));

        messenger.setRevertsAtSend(1);

        vm.expectRevert(abi.encodeWithSelector(ReenteringMessenger.MessengerRefused.selector, 1));
        endpoint.send(1, PAYLOAD);

        assertEq(endpoint.nextNonce(CHAIN_DESTINATION), 0, "the counter rolled back");
        assertEq(messenger.sends(), 0, "and no nonce was consumed");
    }

    // FINDINGS §2.2#4-#8 — the four `uninitialized-local` and the `unused-return`
    // of `contracts/verifiers/Groth16Verifier.sol`.
    //
    // Slither flags the two `(pairs, n)` accumulators of `verify` and `_wellFormed`
    // as never initialized. In Solidity a local of a value type starts at zero by
    // the language rule, so the interesting question is not the declaration but
    // the *use*: does the accumulator really start empty, and is every pair really
    // added? These tests answer that with keys and proofs whose product is one
    // only if the counting is right — a wrong count changes the verdict.

    /// §2.2#4-#7: `n` starts at zero and all four pairs of `verify` are pushed. The
    /// proof is chosen so the pairing product is one **only** with four pairs: drop
    /// any one of them and `verify` returns false. `pairs` itself needs no initial
    /// value — `pushPair` writes six words per pair and `pairingCheck` reads exactly
    /// `n` of them — which is why the detector's four hits are one real question
    /// (`n`) and one non-question (`pairs`).
    function test_R6_37_verify_theAccumulatorStartsEmptyAndAllFourPairsAreCounted() public {
        uint256[2] memory negG1 = Bn254.negate(g1);
        // alpha1 = -G1, beta2 = gamma2 = delta2 = G2, ic = [-G1] (no public input).
        Groth16Verifier verifier = new Groth16Verifier(_key(negG1, g2, g2, g2, _ic(negG1)));
        assertEq(verifier.icLength(), 1, "one public-input commitment, no public input");
        assertEq(verifier.numPublicInputs(), 0, "zero public inputs");

        // e(-a, b)·e(alpha1, beta2)·e(vkX, gamma2)·e(c, delta2)
        //   = e(-G1,G2)·e(-G1,G2)·e(-G1,G2)·e(3G1,G2) = e(G1,G2)^(-1-1-1+3) = 1.
        uint256[2] memory threeG1 = Bn254.ecMul(g1, 3);
        assertTrue(
            verifier.verify(g1, g2, threeG1, new uint256[](0)),
            "four pairs, product one: the accumulator counted them all"
        );

        // The control: the same key with `c = G1` gives the product e(G1,G2)^2,
        // which is not one. If the accumulator were stuck at zero — or if the
        // `n == 0` short-circuit were taken — this would also return true.
        assertFalse(verifier.verify(g1, g2, g1, new uint256[](0)), "three pairs' worth is not one");

        // The verifier's verdict, measured directly against the precompile.
        (bool ok, bool value) = Bn254.pairingCheck(_fourPairs(negG1, threeG1), 4);
        assertTrue(ok, "the precompile read all four pairs");
        assertTrue(value, "and their product is one");
    }

    /// §2.2#4-#5: the accumulator of `_wellFormed` is reset between batches, and
    /// every `ic` entry is still checked. A key with seven commitments flushes the
    /// four-pair batch twice; an off-curve point in the first batch, in the second
    /// batch, and in the leftover tail is refused in all three positions.
    function test_R6_37_wellFormed_checksEveryIcEntryIncludingTheLaterBatches() public {
        // The control first: seven on-curve commitments are accepted.
        Groth16Verifier accepted = new Groth16Verifier(_key(g1, g2, g2, g2, _icFilled(g1, 7)));
        assertEq(accepted.icLength(), 7, "seven commitments installed");

        // ic[1] closes the first batch, ic[5] closes the second, ic[6] is the tail
        // that the final `_accepted` covers.
        _expectMalformedAt(1);
        _expectMalformedAt(5);
        _expectMalformedAt(6);
    }

    /// §2.2#4-#5, and the finding underneath them: a key made only of the
    /// identity passed `_wellFormed`, because `pushPair` skipped an identity pair
    /// instead of rejecting it, so the constructor installed it and `verify` took
    /// its own `n == 0` branch and answered `true` for every statement — the
    /// comment at `Groth16Verifier.verify` said this was "not reachable with a
    /// key that passed the constructor", and this test said it was.
    ///
    /// Since P-08's fix (`_nonDegenerate`, applied 2026-11-02) the constructor
    /// refuses it, which is what this test pins. The triage row stays here rather
    /// than in `P08DegenerateKey.t.sol` because the defect it found was the
    /// discarded identity pair in `pushPair`, not the class of degenerate keys.
    function test_R6_37_wellFormed_theAllIdentityKeyIsRefused() public {
        Groth16Verifier.VerifyingKey memory vk =
            _key(identity, _identity2(), _identity2(), _identity2(), _ic(identity));

        vm.expectRevert(Groth16Verifier.InvalidVerifyingKey.selector);
        new Groth16Verifier(vk);

        // The degenerate key is reproducible, which is what made it a finding: a
        // key of points that are all on the curve, installable by a constructor
        // whose only check was that they were on the curve.
        assertEq(vk.ic.length, 1, "one commitment, no public input");
        assertTrue(Bn254.isInfinity(vk.alpha1), "and the deciding point is the identity");
    }

    /// §2.2#8: the discarded return value of `_accepted` is the *proving* value of
    /// the pairing, not a verdict on the input. A key whose own product is not one
    /// is perfectly installable — as this one is — so a constructor that required
    /// `value` would reject every key in existence.
    function test_R6_37_accepted_theDiscardedValueIsTheProductNotTheVerdict() public {
        // _wellFormed's own pairs: (alpha1,beta2), (ic0,gamma2), (ic0,delta2), with
        // all three G1 points equal to G1: the product is e(G1,G2)^3 ≠ 1.
        Groth16Verifier verifier = new Groth16Verifier(_key(g1, g2, g2, g2, _ic(g1)));
        assertEq(verifier.icLength(), 1, "a key whose product is not one was installed");

        uint256[24] memory pairs;
        uint256 n;
        n = Bn254.pushPair(pairs, n, g1, g2);
        n = Bn254.pushPair(pairs, n, g1, g2);
        n = Bn254.pushPair(pairs, n, g1, g2);
        (bool ok, bool value) = Bn254.pairingCheck(pairs, n);
        assertTrue(ok, "the precompile accepted the points");
        assertFalse(
            value, "and reported a product that is not one: the value the constructor ignores"
        );
    }

    // ------------------------------------------------------- harness plumbing

    /// @dev A verifying key out of its pieces, so each test above states exactly
    ///      which points it installs.
    function _key(
        uint256[2] memory alpha1_,
        uint256[2][2] memory beta2_,
        uint256[2][2] memory gamma2_,
        uint256[2][2] memory delta2_,
        uint256[2][] memory ic_
    ) internal pure returns (Groth16Verifier.VerifyingKey memory vk) {
        vk.alpha1 = alpha1_;
        vk.beta2 = beta2_;
        vk.gamma2 = gamma2_;
        vk.delta2 = delta2_;
        vk.ic = ic_;
    }

    function _ic(uint256[2] memory p) internal pure returns (uint256[2][] memory ic) {
        ic = new uint256[2][](1);
        ic[0] = p;
    }

    function _icFilled(uint256[2] memory p, uint256 length)
        internal
        pure
        returns (uint256[2][] memory ic)
    {
        ic = new uint256[2][](length);
        for (uint256 i = 0; i < length; ++i) {
            ic[i] = p;
        }
    }

    /// @dev `(0, 0)` in G2: the identity, in the encoding `pushPair` skips.
    function _identity2() internal pure returns (uint256[2][2] memory) {
        return [[uint256(0), uint256(0)], [uint256(0), uint256(0)]];
    }

    /// @dev The four pairs `verify` assembles for a key whose `alpha1` and `ic[0]`
    ///      are `-G1` and whose `beta2`/`gamma2`/`delta2` are `G2`, with `a = G1`:
    ///      `(-a, b)`, `(alpha1, beta2)`, `(vkX, gamma2)`, `(c, delta2)`.
    function _fourPairs(uint256[2] memory negG1, uint256[2] memory c)
        internal
        view
        returns (uint256[24] memory pairs)
    {
        uint256 n = Bn254.pushPair(pairs, 0, negG1, g2);
        n = Bn254.pushPair(pairs, n, negG1, g2);
        n = Bn254.pushPair(pairs, n, negG1, g2);
        Bn254.pushPair(pairs, n, c, g2);
    }

    /// @dev Installs a seven-commitment key whose `ic[index]` is off the curve and
    ///      expects the constructor to refuse it.
    function _expectMalformedAt(uint256 index) internal {
        uint256[2][] memory ic = _icFilled(g1, 7);
        ic[index] = offCurve;

        vm.expectRevert(Groth16Verifier.InvalidVerifyingKey.selector);
        new Groth16Verifier(_key(g1, g2, g2, g2, ic));
    }

    /// @dev A send-only endpoint harness on one destination chain.
    function _endpoint(address messenger) internal returns (EndpointHarness endpoint) {
        AVIPMessageEndpoint.Origin[] memory origins = new AVIPMessageEndpoint.Origin[](0);
        AVIPMessageEndpoint.Destination[] memory destinations =
            new AVIPMessageEndpoint.Destination[](1);
        destinations[0] = AVIPMessageEndpoint.Destination({
            blockchainId: CHAIN_DESTINATION, receiver: makeAddr("receiver")
        });
        endpoint = new EndpointHarness(messenger, LOCAL_CHAIN, origins, destinations);
    }

    // ------------------------------------------------------ §2.2#3 constants

    /// @dev This deployment's chain, in the messenger's encoding.
    bytes32 internal constant LOCAL_CHAIN = bytes32(uint256(0xA11CE));

    /// @dev The chain messages are sent to.
    bytes32 internal constant CHAIN_DESTINATION = bytes32(uint256(0xB0B));

    /// @dev A non-empty payload: the codec refuses an empty one.
    bytes internal constant PAYLOAD = hex"2a";
}

/// @dev `AVIPMessageEndpoint` with its two hooks opened, so `_send` can be driven
///      without a concrete channel's policy in the way. The kind is 1 (the
///      commitment kind) only to satisfy the codec's range check; nothing here
///      decodes it.
contract EndpointHarness is AVIPMessageEndpoint {
    /// @notice How many messages this harness has delivered.
    uint256 public delivered;

    constructor(
        address teleporter_,
        bytes32 localBlockchainId_,
        Origin[] memory origins_,
        Destination[] memory destinations_
    ) AVIPMessageEndpoint(teleporter_, localBlockchainId_, origins_, destinations_) {}

    /// @notice Drives the internal `_send` the concrete channels call.
    function send(uint8 kind_, bytes memory payload) external returns (bytes32[] memory) {
        return _send(kind_, payload);
    }

    function _kind() internal pure override returns (uint8) {
        return 1;
    }

    function _deliver(uint8, bytes32, address, uint256, bytes memory) internal override {
        delivered += 1;
    }
}

/// @dev A messenger that calls back into a target **from inside**
///      `sendCrossChainMessage`, i.e. while `_send` is mid-flight, and records the
///      nonce of every envelope it carried. The re-entry is single-shot: the point
///      is the position of the callback, not a recursion.
contract ReenteringMessenger is ITeleporterMessenger {
    /// @notice The message at this index was refused instead of carried.
    error MessengerRefused(uint256 sendIndex);

    address public reentryTarget;
    bytes public reentryData;
    bool public reentryArmed;
    uint256 public reentryAttempts;
    bool public lastReentrySucceeded;

    /// @notice How many times `sendCrossChainMessage` was entered.
    uint256 public sends;
    /// @notice The index of the send that reverts, or 0 for none.
    uint256 public revertsAtSend;

    bytes32[] private _ids;
    uint256[] private _nonces;

    function arm(address target, bytes calldata data) external {
        reentryTarget = target;
        reentryData = data;
        reentryArmed = true;
    }

    function setRevertsAtSend(uint256 index) external {
        revertsAtSend = index;
    }

    function idAt(uint256 index) external view returns (bytes32) {
        return _ids[index];
    }

    function nonceAt(uint256 index) external view returns (uint256) {
        return _nonces[index];
    }

    function sendCrossChainMessage(TeleporterMessageInput calldata messageInput)
        external
        returns (bytes32 id)
    {
        sends += 1;
        if (sends == revertsAtSend) revert MessengerRefused(sends);

        (, uint256 nonce,) = abi.decode(messageInput.message, (uint8, uint256, bytes));
        id = keccak256(
            abi.encode(
                messageInput.destinationBlockchainID, messageInput.destinationAddress, nonce, sends
            )
        );
        _ids.push(id);
        _nonces.push(nonce);

        if (reentryArmed) {
            reentryArmed = false;
            reentryAttempts += 1;
            (bool ok,) = reentryTarget.call(reentryData);
            lastReentrySucceeded = ok;
        }
    }
}
