// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Groth16Verifier} from "../contracts/verifiers/Groth16Verifier.sol";
import {Bn254} from "../contracts/verifiers/Bn254.sol";
import {Groth16Fixtures} from "./fixtures/Groth16Fixtures.sol";
import {M4dGroth16Fixtures} from "./fixtures/M4dGroth16Fixtures.sol";

/// WHAT IS TESTED
/// --------------
/// P-08 (`docs/audit/open-items.md`, lane `T1-M1`): `Groth16Verifier` installs a
/// key that accepts every statement. The finding is stated as "the all-identity
/// key passes `_wellFormed`", which is the smallest instance, not the whole
/// class. These tests characterise the class by re-deriving it from the
/// equation, because a fix has to be sufficient for the class and not only for
/// the example.
///
/// Writing `s(·)` for the G1 scalar of a point and `t(·)` for the G2 scalar
/// (`e(u·G1, w·G2) = e(G1,G2)^(u·w)`), the equation `verify` checks is
///
///     -s(a)·t(b) + a'·b' + s(vk_x)·g' + s(c)·d' ≡ 0        (mod r)
///     vk_x = ic[0] + Σ_i x_i · ic[i+1]
///
/// for the installed key `(α = a'·G1, β = b'·G2, γ = g'·G2, δ = d'·G2, ic)`,
/// the proof `(A, B, C)` and the statement `x`. The key is fixed at deployment;
/// the proof and the statement are the caller's.
///
///     **A key is degenerate iff that equation holds, for every admissible
///     `x`, with some proof.** `B = O` and `C = O` is always such a proof (the
///     identity exists in both groups and `pushPair` drops those pairs), so
///     degeneracy is exactly
///
///         a'·b' + s(vk_x)·g' = 0   for every admissible x.
///
/// There are two ways to satisfy that, and only two:
///
///   1. `g' = 0` and `a'·b' = 0`: `gamma2` is the identity **and** `alpha1` or
///      `beta2` is. `verify` then takes its `n == 0` branch.
///   2. `s(vk_x)` does not depend on `x` (every `ic[i]`, `i >= 1`, is the
///      identity: **no statement word is bound**) and `a'·b' + s(ic[0])·g' = 0`
///      — one pairing relation the installer can arrange (e.g. `γ = β`,
///      `ic[0] = -α`). In this family **no point of the key is the identity**.
///
/// Hence "reject the identity" is necessary and *not* sufficient, and the
/// comment on `verify`'s `n == 0` line ("Not reachable with a key that passed
/// the constructor") was false for both families. Families A–D below are the
/// four ways of falling into 1-2; family E is the partial case, where the key
/// binds every word but one and accepts every value of that word.
///
/// THE FIX, AND WHAT THIS FILE ASSERTS NOW
/// ---------------------------------------
/// The fix of `p08-degenerate-keys.md` §4 is **applied**: the constructor now
/// calls `_nonDegenerate` after `_wellFormed`, and the `n == 0` comment is true
/// again. `P-08` was reclassified out of `T1-M1` by the owner on 2026-11-02
/// (`docs/grants/team1-reserved-work.md` §6, decision 7), with the re-anchor
/// still pending the v0.2.3 merge.
///
/// So this file asserts the **refusal** of every family. The measured
/// **acceptance** of each — the evidence that the class was real — is the table
/// in §3 of that document, taken against the pre-fix contract at commit
/// `319e574`; it cannot be re-run here, because these keys no longer install.
/// What the pre-fix contract did is quoted per family in the comment above each
/// test, so the regression reads as a reversal rather than as an assertion with
/// no history.
///
///       forge test --match-path test/P08DegenerateKey.t.sol     # 13 passed
///
/// WHAT IS NOT TESTED, AND WHY
/// ---------------------------
/// - **Linearly dependent `ic` entries that are not the identity** (`ic[1] =
///   -ic[2]`, which un-binds the combination `x_0 - x_1` rather than a single
///   word) are not detectable on-chain without discrete logs. That is out of
///   reach of any constructor check and therefore of this file: it is a property
///   of the key's provenance, i.e. of the ceremony (§5 of the same document).
/// - Nothing is claimed about a key beyond the two fixtures in the tree, and
///   nothing about gas. The precompiles are the local `revm` ones.
contract P08DegenerateKeyTest is Test {
    /// @dev The G1 generator, `(1, 2)`.
    uint256[2] internal g1 = [uint256(1), uint256(2)];

    /// @dev `-G1`, filled in `setUp` from `Bn254.negate` so the modulus is not
    ///      transcribed here.
    uint256[2] internal negG1;

    /// @dev `(0, 0)`, this codebase's encoding of the point at infinity in G1.
    uint256[2] internal identityG1 = [uint256(0), uint256(0)];

    /// @dev The G2 generator in the natural `(c0, c1)` order, as in
    ///      `test/Bn254.t.sol`, so the pairs are accepted by the precompile.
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

    /// @dev `(0, 0)` in both coordinates: the identity in G2, which `pushPair`
    ///      drops as well.
    uint256[2][2] internal identityG2 = [[uint256(0), uint256(0)], [uint256(0), uint256(0)]];

    function setUp() public {
        vm.warp(1_700_000_000);
        negG1 = Bn254.negate(g1);
    }

    // -------------------------------------------------- the four whole classes

    /// Family A: `alpha1 = O` and `gamma2 = O`.
    ///
    /// **Before the fix it installed.** With the proof `B = C = O` every pair of
    /// `verify` was dropped — `(α, β)` because `α` was the identity, `(vk_x, γ)`
    /// because `γ` was — so `n == 0` and the answer was `true` for any statement
    /// and any `A` (§3, row A of `p08-degenerate-keys.md`). `_nonDegenerate`
    /// rule 1 refuses it on `alpha1`.
    function test_P08_familyA_identityAlphaAndIdentityGammaIsRefused() public {
        _expectRejected(_key(identityG1, g2, identityG2, g2, _icFilled(g1, 5)));
    }

    /// Family B: `alpha1 = O` and every `ic` entry is `O`, so no statement word
    /// was bound and `vk_x` was the identity for every statement.
    ///
    /// **Before the fix it installed**: `_wellFormed` saw only pairs containing
    /// an identity, dropped all of them, and accepted. Two rules catch it now —
    /// rule 1 on `alpha1` and rule 2 on `ic[1..]` — and this test pins the
    /// outcome, not which rule fires first.
    function test_P08_familyB_identityAlphaAndNoBindingIcIsRefused() public {
        _expectRejected(_key(identityG1, g2, g2, g2, _icFilled(identityG1, 5)));
    }

    /// Family C: `beta2 = O` with every `ic` entry `O`: `e(α, β) = 1` because `β`
    /// was the identity, and `vk_x = O` because nothing was bound.
    ///
    /// **Before the fix it installed** (§3, row C). Rule 1 refuses it on
    /// `beta2`; no `alpha1` is involved, which is why rule 1 is written over all
    /// four key points and not only over `alpha1`.
    function test_P08_familyC_identityBetaAndNoBindingIcIsRefused() public {
        _expectRejected(_key(g1, identityG2, g2, g2, _icFilled(identityG1, 5)));
    }

    /// Family D: **no point of the deciding key is the identity.** `α = G1`,
    /// `β = γ = δ = G2`, `ic[0] = -G1` and `ic[1..4] = O`, so `vk_x = -G1` for
    /// every statement and `e(α,β)·e(vk_x,γ) = e(G1,G2)·e(-G1,G2) = 1`. `n == 2`
    /// there: the precompile ran, and reported that the product of two real
    /// pairs is one.
    ///
    /// **Before the fix it installed** (§3, row D). This is the test that says
    /// why "reject the identity" is not the fix: the assertions below establish
    /// that rule 1 cannot be what refuses this key — not one of its points is
    /// the identity — so the refusal comes from rule 2, the unbound `ic[1..]`.
    function test_P08_familyD_noIdentityAnywhereAndItIsRefused() public {
        Groth16Verifier.VerifyingKey memory vk = _key(g1, g2, g2, g2, _icOffsetOnly(negG1));

        assertFalse(Bn254.isInfinity(vk.alpha1), "alpha1 is not the identity");
        assertFalse(_isInfinity2(vk.beta2), "beta2 is not the identity");
        assertFalse(_isInfinity2(vk.gamma2), "gamma2 is not the identity");
        assertFalse(_isInfinity2(vk.delta2), "delta2 is not the identity");
        for (uint256 i = 1; i < vk.ic.length; ++i) {
            assertTrue(Bn254.isInfinity(vk.ic[i]), "and the unbinding entries are");
        }

        _expectRejected(vk);
    }

    // ------------------------------------------------------- the partial class

    /// Family E: one `ic` entry is the identity and the rest are not, so word 1
    /// was unbound while words 0, 2 and 3 bound: a genuine proof (`C ≠ O`, the
    /// precompile computing the product) accepted for a statement and for every
    /// statement that differed only in word 1.
    ///
    /// **Before the fix it installed** (§3, row E). Nothing in it is degenerate
    /// in the sense of A–D — no `alpha1`/`beta2`/`gamma2`/`delta2` is the
    /// identity and the proof is real — so rule 1 does not see it; rule 2
    /// refuses it on `ic[2]`, the entry that should bind word 1. This is the
    /// shape that would reopen `P-01` if the unbound word were `validator`.
    function test_P08_familyE_oneIdentityIcIsRefused() public {
        _expectRejected(_key(g1, g2, g2, g2, _icOneWordUnbound()));
    }

    /// The positive control for family E, and the reason rule 2 is not "reject
    /// keys with many `ic` entries": the same key with the missing commitment put
    /// back binds all four words and installs. Without this, a `_nonDegenerate`
    /// that refused every four-input key would pass the five tests above.
    function test_P08_familyE_theSameKeyWithEveryWordBoundInstalls() public {
        uint256[2][] memory ic = _icOneWordUnbound();
        ic[2] = g1; // word 1's commitment, the entry family E leaves out

        Groth16Verifier verifier = new Groth16Verifier(_key(g1, g2, g2, g2, ic));
        assertEq(verifier.numPublicInputs(), 4, "four bound words install");
    }

    // ---------------------------------------------- one position at a time

    /// Only `ic[1]` is the identity: word 0 is unbound while words 1–3 are.
    /// Rule 2 must be a loop over every `i >= 1`, not a check of the first and
    /// last entry: a fix that sampled the ends would install this.
    function test_P08_icPosition1AtInfinityIsRefused() public {
        _expectRejected(_key(g1, g2, g2, g2, _icWithHole(1)));
    }

    /// Only `ic[3]` is the identity, so word 2 is unbound.
    function test_P08_icPosition3AtInfinityIsRefused() public {
        _expectRejected(_key(g1, g2, g2, g2, _icWithHole(3)));
    }

    /// Only `ic[4]` is the identity, so word 3 — the last one — is unbound.
    /// **This is the position that a loop written `i < vk.ic.length - 1` leaves
    /// unguarded**: with that bound the test fails by installing the key.
    function test_P08_icPosition4AtInfinityIsRefused() public {
        _expectRejected(_key(g1, g2, g2, g2, _icWithHole(4)));
    }

    /// `ic[0]` **is** the identity and the key installs: it is the constant
    /// wire, not an input. The four words are bound by `ic[1..4]`, so refusing
    /// this key would forbid a legitimate key whose constant term is zero —
    /// which is why rule 2 starts at `i = 1` and not at `i = 0`.
    function test_P08_icZeroAtInfinityWithEveryWordBoundInstalls() public {
        uint256[2][] memory ic = _icWithHole(0);

        Groth16Verifier verifier = new Groth16Verifier(_key(g1, g2, g2, g2, ic));
        assertEq(verifier.numPublicInputs(), 4, "a zero constant term is not a degenerate key");
        assertTrue(Bn254.isInfinity(verifier.icAt(0)), "ic[0] is the identity");
    }

    /// A G2 point with **one** of its two `Fp2` coordinates at the origin, in
    /// each of the three G2 slots and in both shapes (`x = O` and `y = O`).
    ///
    /// This is the test that separates `_isInfinity2`'s `||` from an `&&`. On
    /// this curve **no point has a zero coordinate**: `b2 = 3/(9+i)` is not a
    /// square in `Fp2`, so `x = O` has no solution, and `#E'(Fp2) = h2·r` is
    /// odd, so there is no point of order 2 and `y = O` has none either. A
    /// half-zero G2 is therefore necessarily *off* the curve — and `pushPair`
    /// drops the pair before the precompile can reject it (`Bn254.sol:145`:
    /// `isInfinity(g2[0]) || isInfinity(g2[1])`). So `_wellFormed` never sees
    /// this point, `verify` silently drops every pair that mentions it, and the
    /// key ends up with a deciding point that binds nothing. With `&&` in
    /// `_isInfinity2` all six of these keys install.
    function test_P08_aG2WithOneCoordinateAtTheOriginIsRefused() public {
        uint256[2][2] memory xZero = [[uint256(0), uint256(0)], g2[1]];
        uint256[2][2] memory yZero = [g2[0], [uint256(0), uint256(0)]];

        _expectRejected(_key(g1, xZero, g2, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, xZero, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, g2, xZero, _icFilled(g1, 5)));

        _expectRejected(_key(g1, yZero, g2, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, yZero, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, g2, yZero, _icFilled(g1, 5)));
    }

    // --------------------------------------------------- what the fix must keep

    /// The compatibility half of the regression: the two keys in the tree use no
    /// identity point and bind every word, so the check proposed in §4 of
    /// `p08-degenerate-keys.md` keeps both. A fix that rejected a shipped key
    /// would be a worse bug than the one it closed.
    function test_P08_theTwoShippedKeysUseNoIdentityAndBindEveryWord() public pure {
        _assertWellFormedForKey(M4dGroth16Fixtures.verifyingKey());
        _assertWellFormedForKey(Groth16Fixtures.verifyingKey());
    }

    // ------------------------------------------------------------- the class

    /// The regression test of P-08, and the one that fails if `_nonDegenerate`
    /// is ever weakened: every key the tests above install, in one place.
    /// It is redundant with them on purpose — a class-level assertion reads as
    /// the finding, while the family tests read as the derivation.
    function test_P08_theConstructorRefusesEveryDegenerateKey() public {
        // A, B, C, D, E — the five keys the five family tests install.
        _expectRejected(_key(identityG1, g2, identityG2, g2, _icFilled(g1, 5)));
        _expectRejected(_key(identityG1, g2, g2, g2, _icFilled(identityG1, 5)));
        _expectRejected(_key(g1, identityG2, g2, g2, _icFilled(identityG1, 5)));
        _expectRejected(_key(g1, g2, g2, g2, _icOffsetOnly(negG1)));
        _expectRejected(_key(g1, g2, g2, g2, _icOneWordUnbound()));

        // The three ic holes, one per position, plus the six half-zero G2 slots.
        _expectRejected(_key(g1, g2, g2, g2, _icWithHole(1)));
        _expectRejected(_key(g1, g2, g2, g2, _icWithHole(3)));
        _expectRejected(_key(g1, g2, g2, g2, _icWithHole(4)));

        uint256[2][2] memory xZero = [[uint256(0), uint256(0)], g2[1]];
        uint256[2][2] memory yZero = [g2[0], [uint256(0), uint256(0)]];
        _expectRejected(_key(g1, xZero, g2, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, xZero, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, g2, xZero, _icFilled(g1, 5)));
        _expectRejected(_key(g1, yZero, g2, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, yZero, g2, _icFilled(g1, 5)));
        _expectRejected(_key(g1, g2, g2, yZero, _icFilled(g1, 5)));
    }

    // ------------------------------------------------------- harness plumbing

    function _expectRejected(Groth16Verifier.VerifyingKey memory vk) internal {
        vm.expectRevert(Groth16Verifier.InvalidVerifyingKey.selector);
        new Groth16Verifier(vk);
    }

    function _assertWellFormedForKey(Groth16Verifier.VerifyingKey memory vk) internal pure {
        assertFalse(Bn254.isInfinity(vk.alpha1), "alpha1 is not the identity");
        assertFalse(_isInfinity2(vk.beta2), "beta2 is not the identity");
        assertFalse(_isInfinity2(vk.gamma2), "gamma2 is not the identity");
        assertFalse(_isInfinity2(vk.delta2), "delta2 is not the identity");
        for (uint256 i = 1; i < vk.ic.length; ++i) {
            assertFalse(Bn254.isInfinity(vk.ic[i]), "an ic entry at infinity un-binds its word");
        }
    }

    /// @dev A verifying key out of its pieces, so each test states exactly which
    ///      points it installs.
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

    /// @dev A five-entry `ic` with exactly one hole at `hole`, everything else
    ///      `g1`. `_icWithHole(0)` is the positive control: the constant term is
    ///      the identity and every word is still bound.
    function _icWithHole(uint256 hole) internal view returns (uint256[2][] memory ic) {
        ic = new uint256[2][](5);
        for (uint256 i = 0; i < 5; ++i) {
            ic[i] = i == hole ? [uint256(0), uint256(0)] : g1;
        }
    }

    /// @dev Family D's `ic`: an offset and no bound word.
    function _icOffsetOnly(uint256[2] memory offset)
        internal
        pure
        returns (uint256[2][] memory ic)
    {
        ic = new uint256[2][](5);
        ic[0] = offset;
        for (uint256 i = 1; i < 5; ++i) {
            ic[i] = [uint256(0), uint256(0)];
        }
    }

    /// @dev Family E's `ic`: `+1` from `ic[0]`, then `+x_0`, word 1 unbound,
    ///      `+x_2`, `+x_3`.
    function _icOneWordUnbound() internal view returns (uint256[2][] memory ic) {
        ic = new uint256[2][](5);
        ic[0] = g1;
        ic[1] = g1;
        ic[2] = [uint256(0), uint256(0)];
        ic[3] = g1;
        ic[4] = g1;
    }

    /// @dev A G2 point is the identity in this codebase's encoding when either of
    ///      its two `Fp2` coordinates is `(0, 0)`, which is the test
    ///      `Bn254.pushPair` applies before dropping the pair.
    function _isInfinity2(uint256[2][2] memory p) internal pure returns (bool) {
        return Bn254.isInfinity(p[0]) || Bn254.isInfinity(p[1]);
    }
}
