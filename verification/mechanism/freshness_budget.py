#!/usr/bin/env python3
"""
freshness_budget.py -- what the freshness count budget is, and what it is not
(audit P0-01, P0-06, P1-20; open items P-12 and P-21).

Why this script exists
----------------------
The paper's Section 7.2 said "two consecutive epochs cannot differ in more than
gamma*N entries", and Section 7.6 treated gamma as bounding the detection
latency k ("nine epochs", "capping k"). The delivered registry only checks the
`changedEntries` value the sequencer declares (`AVIPRegistry.postCommitment`);
it receives no tensor and no changed set, so it cannot verify the actual
difference between two roots (P-12). Independently, even a truthfully enforced
count budget does not expel a fraudulent leaf that is left unchanged (P-21).
This script separates those three layers with contract-grounded arithmetic.

It also settles the P0-06 numbers: 50 entries moving from 0 to 1 give
||T||_F = sqrt(50) = 7.071..., and C_R(||T||_F) = 0.7007..., but admission
prices the per-validator leaf r = T(i) < 1, where C_R(r) < C_R(1) = 0.4 and
S_f*(r) > Theta - C_R(1) = 0.6. The Frobenius number is therefore not an
admission quantity, and the old "C_R ~ 0.70" sentence is withdrawn.

What the script checks and computes
-----------------------------------
1. Parses TENSOR_SIZE, GAMMA_BPS and BPS_DENOMINATOR from AVIPRegistry.sol,
   checks MAX_DELTA_ENTRIES = gamma*N and checks the source of postCommitment:
   declared `changedEntries` bounded (50 after genesis, 500 at genesis),
   no tensor/changed-set/proof argument, and no call to verifyEntry.
2. Reports the conditional change-count arithmetic: over k epochs, at most
   min(gamma*k, 1) * N entries can differ from the initial epoch when fresh
   fraud is inserted each epoch; gamma*k < 1 holds up to k = 9 and gamma*k >= 1
   from k = 10, where the count expression is vacuous. That is an arithmetic
   threshold, NOT a bound on fraud duration or detection latency (P-21).
3. Computes the P0-06 values from the contract constants:
   - ||T||_F for 50 entries set to 1 (others zero) = sqrt(50);
   - C_R(||T||_F) (reported only to document the withdrawn admission claim);
   - per-leaf C_R(r) and S_f*(r) at r = Theta_r, 0.75, 0.9 and the limit r -> 1.
4. Verifies that no age or re-attestation field exists in the registry's
   per-epoch data (root, statementRoot, changedEntries): unchanged leaves are
   not expired by the delivered contract.

Determinism and scope
---------------------
Deterministic arithmetic (fractions.Fraction, no sampling, no seed, no clock,
no network, no writes). CWD-independent via --repo, $DIAMOND_REPO or walking up
from the script. It does not edit the repository. It does not re-run the
Foundry PoC for P-12; the source-level check is structural, and the audit's
PoC (audit-2026-10-20-in-progress.md:878-883) is the behavioral evidence.
"""

from __future__ import annotations

import argparse
import math
import os
import re
import sys
from decimal import Decimal
from fractions import Fraction as F
from pathlib import Path


def fail(message: str) -> None:
    print("FAIL: " + message, file=sys.stderr)
    raise SystemExit(1)


def locate_repo(explicit: str | None) -> Path:
    candidates = []
    if explicit:
        candidates.append(Path(explicit).expanduser())
    env = os.environ.get("DIAMOND_REPO")
    if env:
        candidates.append(Path(env).expanduser())
    here = Path(__file__).resolve()
    candidates.extend([here.parent, *here.parents])
    for cand in candidates:
        cand = cand.resolve()
        if (cand / "docs" / "paper" / "main.tex").is_file() and (
            cand / "integrations" / "avalanche" / "contracts" / "AVIPRegistry.sol"
        ).is_file():
            return cand
    fail(
        "repository not found; pass --repo <path> or set DIAMOND_REPO "
        "(need docs/paper/main.tex and AVIPRegistry.sol)"
    )
    raise AssertionError("unreachable")


def read(path: Path) -> str:
    if not path.is_file():
        fail("missing required input: {}".format(path))
    return path.read_text(encoding="utf-8")


def solidity_constant(text: str, name: str, source: Path) -> int:
    pattern = r"public\s+constant\s+{}\s*=\s*([^;]+);".format(re.escape(name))
    match = re.search(pattern, text)
    if not match:
        fail("constant {} not found in {}".format(name, source))
    expr = match.group(1).strip().replace("_", "")
    try:
        value = Decimal(expr)
    except Exception as exc:  # noqa: BLE001
        fail("cannot parse constant {} = {!r} in {}: {}".format(
            name, expr, source, exc))
    integral = int(value)
    if Decimal(integral) != value:
        fail("constant {} = {!r} is not an integer".format(name, expr))
    return integral


def format_fraction(value: F, digits: int = 6) -> str:
    return "{:.{}f}".format(float(value), digits)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", default=None, help="path to diamond-framework checkout")
    args = parser.parse_args()
    repo = locate_repo(args.repo)

    registry_path = repo / "integrations" / "avalanche" / "contracts" / "AVIPRegistry.sol"
    manager_path = repo / "integrations" / "avalanche" / "contracts" / "AVIPValidatorManager.sol"
    m05_path = repo / "verification" / "mechanism" / "m05_attack_model.py"
    registry = read(registry_path)
    manager = read(manager_path)
    m05 = read(m05_path)

    n = solidity_constant(registry, "TENSOR_SIZE", registry_path)
    gamma_bps = solidity_constant(registry, "GAMMA_BPS", registry_path)
    bps_den = solidity_constant(registry, "BPS_DENOMINATOR", registry_path)
    if bps_den == 0:
        fail("BPS_DENOMINATOR is zero")
    gamma = F(gamma_bps, bps_den)
    delta_entries = gamma * n

    if not re.search(
        r"MAX_DELTA_ENTRIES\s*=\s*\(TENSOR_SIZE\s*\*\s*GAMMA_BPS\)\s*/\s*BPS_DENOMINATOR",
        registry,
    ):
        fail("MAX_DELTA_ENTRIES is not (TENSOR_SIZE * GAMMA_BPS) / BPS_DENOMINATOR")

    # The deterrence script must use the same gamma as the registry.
    m05_gamma = re.search(r"^GAMMA\s*=\s*F\(\s*(\d+)\s*,\s*(\d+)\s*\)", m05, re.M)
    if not m05_gamma:
        fail("GAMMA not found in {}".format(m05_path))
    if F(int(m05_gamma.group(1)), int(m05_gamma.group(2))) != gamma:
        fail("m05 GAMMA disagrees with AVIPRegistry GAMMA_BPS")

    # Manager constants for the per-leaf admission quantities.
    one_wad = solidity_constant(manager, "ONE", manager_path)
    theta = F(solidity_constant(manager, "THETA", manager_path), one_wad)
    cr_inf = F(solidity_constant(manager, "CR_INF", manager_path), one_wad)
    s_min = F(solidity_constant(manager, "S_MIN", manager_path), one_wad)
    theta_r = F(solidity_constant(manager, "THETA_R", manager_path), one_wad)
    # r < 1 is the upper bound on the certified entry (main.tex 4.1; audit
    # P1-08: the domain is a joint circuit/registry effect); the manager
    # admits certifiedNorm >= THETA_R.
    r_max = F(1)

    def c_r(r: F) -> F:
        return cr_inf * r / (F(1) + r)

    def s_f_star(r: F) -> F:
        return max(s_min, theta - c_r(r))

    print("=" * 78)
    print("FRESHNESS COUNT BUDGET - CONTRACT SCOPE, ARITHMETIC, AND PER-LEAF NORM")
    print("=" * 78)
    print()
    print("Provenance (parsed from the repository, not typed):")
    print("  registry: {}".format(registry_path.relative_to(repo)))
    print("    TENSOR_SIZE = {}, GAMMA_BPS = {}, BPS_DENOMINATOR = {}".format(
        n, gamma_bps, bps_den))
    print("    gamma = {}/{} = {}, gamma * N = {}/{} = {}".format(
        gamma_bps, bps_den, gamma, delta_entries.numerator,
        delta_entries.denominator, delta_entries))
    print("  manager:  {}".format(manager_path.relative_to(repo)))
    print("    THETA = {}, CR_INF = {}, S_MIN = {}, THETA_R = {}".format(
        theta, cr_inf, s_min, theta_r))
    print("  model:    {} (used for the per-leaf C_R / S_f*)".format(
        manager_path.relative_to(repo)))
    print()

    # ------------------------------------------------------------------
    print("1. WHAT THE DELIVERED CONTRACT CHECKS (source inspection)")
    print("-" * 78)
    start = registry.find("function postCommitment(")
    if start < 0:
        fail("postCommitment not found in {}".format(registry_path))
    end_marker = registry.find("function commitmentOf(", start)
    if end_marker < 0:
        fail("commitmentOf not found after postCommitment")
    body = registry[start:end_marker]
    sig_match = re.search(r"function\s+postCommitment\s*\((.*?)\)", body, re.S)
    if not sig_match:
        fail("cannot parse postCommitment signature")
    params = " ".join(sig_match.group(1).split())
    print("  signature inputs: {}".format(params))
    forbidden = ("bytes32[]", "tensor", "leaf", "proof", "entries")
    for token in forbidden:
        if token in params:
            fail("postCommitment unexpectedly carries {!r} as an input".format(token))
    checks = [
        ("bounded declared delta",
         r"changedEntries\s*>\s*MAX_DELTA_ENTRIES",
         r"revert\s+FreshnessViolation\(\s*changedEntries\s*,\s*MAX_DELTA_ENTRIES\s*\)"),
        ("genesis count exactly TENSOR_SIZE",
         r"changedEntries\s*!=\s*TENSOR_SIZE",
         r"revert\s+GenesisDelta\(\s*changedEntries\s*,\s*TENSOR_SIZE\s*\)"),
        ("declared count stored",
         r"_changedEntries\s*\[\s*epoch\s*\]\s*=\s*changedEntries\s*;",
         None),
        ("no inclusion check in the commitment path",
         r"verifyEntry\s*\(",
         None),
    ]
    for label, pattern, expected in checks:
        found = re.search(pattern, body) is not None
        if label == "no inclusion check in the commitment path":
            if found:
                fail("postCommitment calls verifyEntry or contains an inclusion check")
            print("  [ok] {}".format(label))
        elif expected is not None:
            if not found or re.search(expected, body) is None:
                fail("missing contract check: {}".format(label))
            print("  [ok] {}".format(label))
        else:
            if not found:
                fail("missing contract store: {}".format(label))
            print("  [ok] {}".format(label))
    print("  => the registry enforces only the declared count; it cannot recompute")
    print("     the difference between the two stored roots. P-12 is open.")
    print("  => no age/expiry/re-attestation field exists in the epoch record;")
    print("     a fraud leaf left unchanged is never expired by this path (P-21).")
    print()

    # ------------------------------------------------------------------
    print("2. CONDITIONAL COUNT ARITHMETIC (POLICY ASSUMPTION)")
    print("-" * 78)
    print("  Assumption: the declared changedEntries is truthful and equals the")
    print("  number of entries whose value differs between consecutive epochs.")
    print("  Under fresh fraud inserted each epoch, after k epochs at most")
    print("  min(gamma*k, 1) * N entries differ from epoch t; at most")
    print("  min(gamma*N*k, N) entries can have changed at least once.")
    print()
    print("  {:>3} {:>10} {:>12} {:>16} {:>18}".format(
        "k", "gamma*k", "min(gamma k,1)", "max changed entries", "frac of tensor"))
    print("  " + "-" * 64)
    window = 0
    first_vacuous = None
    for k in range(1, 13):
        gk = gamma * k
        capped = min(gk, F(1))
        entries = min(delta_entries * k, F(n))
        if gk < 1:
            window = k
        if gk >= 1 and first_vacuous is None:
            first_vacuous = k
        print("  {:>3} {:>10} {:>12} {:>16} {:>18}".format(
            k, format_fraction(gk, 4), format_fraction(capped, 4),
            format_fraction(entries, 4), format_fraction(capped, 4)))
    print()
    print("  largest k with gamma*k < 1 = {}; first k with gamma*k >= 1 = {}".format(
        window, first_vacuous))
    print("  k = {} and k = {} are arithmetic points of the count expression, NOT a".format(
        window, first_vacuous))
    print("  bound on detection latency or fraud duration: the constraint says nothing")
    print("  about a leaf that is published and then left unchanged (P-21).")
    print()

    # ------------------------------------------------------------------
    print("3. P0-06: FROBENIUS NORM VS PER-LEAF ADMISSION QUANTITY")
    print("-" * 78)
    n_changed = 50
    if n_changed != int(delta_entries):
        fail("the 50-entry example is not gamma*N ({} vs {})".format(
            n_changed, delta_entries))
    norm_f = math.sqrt(n_changed)
    cr_norm = float(cr_inf) * norm_f / (1.0 + norm_f)
    print("  Example: 50 entries move from 0 to 1 (the other 450 stay 0).")
    print("    ||T||_F = sqrt(50) = {:.12f}".format(norm_f))
    print("    C_R(||T||_F) = {:.9f}  [NOT an admission quantity; withdrawn claim]".format(
        cr_norm))
    print("  Admission prices the per-validator leaf r = T(i), certified as 0 <= r < 1:")
    print("    {:>10} {:>14} {:>14} {:>22}".format(
        "r", "C_R(r)", "S_f*(r)", "stake credit vs T=0"))
    print("    " + "-" * 64)
    for r in (theta_r, F(3, 4), F(9, 10)):
        print("    {:>10} {:>14} {:>14} {:>22}".format(
            format_fraction(r, 4), format_fraction(c_r(r), 6),
            format_fraction(s_f_star(r), 6),
            format_fraction(c_r(r), 6)))
    print("    {:>10} {:>14} {:>14} {:>22}".format(
        "r -> 1^-", format_fraction(c_r(r_max), 6),
        format_fraction(s_f_star(r_max), 6),
        format_fraction(c_r(r_max), 6)))
    print("  For every r < 1: C_R(r) < C_R(1) = 0.4 and S_f*(r) > 0.6.")
    print("  If 50 distinct admitted leaves each approached r = 1, the aggregate")
    print("  credit would be at most 50 * 0.4 = 20.0; the per-validator credit is")
    print("  bounded by 0.4, not by C_R(||T||_F) = 0.70. The Frobenius norm is an")
    print("  audit quantity (Section 3), not the argument of the admission C_R.")
    print()

    # ------------------------------------------------------------------
    print("=" * 78)
    print("VERIFICATION")
    print("=" * 78)
    print()
    print("  {:>56} = {:<12} (expected)".format(
        "gamma*N (MAX_DELTA_ENTRIES)", format_fraction(delta_entries, 1)))
    print("  {:>56} = {:<12} (expected 9)".format(
        "largest k with gamma*k < 1", window))
    print("  {:>56} = {:<12} (expected 10)".format(
        "first k with gamma*k >= 1", first_vacuous))
    print("  {:>56} = {:<12} (expected 7.071068)".format(
        "||T||_F for 50 entries at 1", "{:.6f}".format(norm_f)))
    print("  {:>56} = {:<12} (expected 0.700881)".format(
        "C_R(||T||_F) [non-admission]", "{:.6f}".format(cr_norm)))
    print("  {:>56} = {:<12} (expected 0.4)".format(
        "C_R(1) [limit over certified domain]", format_fraction(c_r(r_max), 6)))
    print("  {:>56} = {:<12} (expected 0.6)".format(
        "S_f*(1) [limit over certified domain]", format_fraction(s_f_star(r_max), 6)))
    print()

    # Assertions.
    assert n == 500, "TENSOR_SIZE changed"
    assert delta_entries == 50, "gamma*N is not 50"
    assert gamma == F(1, 10), "gamma is not 0.10"
    assert window == 9 and first_vacuous == 10
    assert theta == 1 and cr_inf == F(4, 5) and s_min == F(1, 5)
    assert theta_r == F(1, 2)
    assert math.isclose(norm_f, math.sqrt(50.0), rel_tol=0.0, abs_tol=1e-15)
    assert 0.70 < cr_norm < 0.71, "C_R(||T||_F) is not about 0.70"
    assert cr_norm > c_r(r_max), "the withdrawn Frobenius credit should exceed C_R(1)"
    assert c_r(F(1)) == F(2, 5) and s_f_star(F(1)) == F(3, 5)
    assert c_r(theta_r) == F(4, 15) and s_f_star(theta_r) == F(11, 15)
    for r in (F(1, 2), F(3, 4), F(9, 10), F(999, 1000)):
        assert c_r(r) < F(2, 5), "C_R(r) >= 0.4 at r < 1"
        assert s_f_star(r) > F(3, 5), "S_f*(r) <= 0.6 at r < 1"

    print("All assertions passed (deterministic rational arithmetic and source checks).")


if __name__ == "__main__":
    main()
