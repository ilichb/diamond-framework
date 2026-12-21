#!/usr/bin/env python3
"""
admissible_fee.py -- F0* on the domain the delivered manager admits (audit P0-02).

Why this script exists
----------------------
The paper's Section 6.4 derives the IR-saturating posted price at the
*unrestricted* worst-case type (omega_max, T = 0):

    F0* = pi_val - omega_max * Theta = 0.15 - 0.10 * 1.0 = 0.0500.

The delivered manager (`AVIPValidatorManager.admit`) rejects
`certifiedNorm < THETA_R = 0.5`, and the admission path confines the certified
entry to `r < 1` (Section 4.1; audit P1-08: the domain is a joint
circuit/registry effect). Therefore `T = 0` is not an admissible type, and
0.0500 is not the optimum of the domain the protocol can admit. This script
derives the admissible optimum from the contract constants and evaluates IR
over the admitted types.

What it computes
----------------
1. The unconstrained-domain reference (T = 0), for continuity with the paper.
2. The admissible-domain worst-case type (omega_max, r = Theta_r) and its exact
   IR-saturating fee F0*_adm = 23/300 = 0.076666...
3. The exact fee threshold F0_max(omega_max, r) and the IR margin at F0 = 0.05,
   F0 = 0.06, F0 = F0*_adm and F0 = 1.2 * F0*_adm.
4. A seeded Monte Carlo on the admitted domain: N_VALIDATORS = 1000,
   omega ~ Uniform[0.01, 0.10], r ~ Uniform[Theta_r, 1), RNG_SEED = 42,
   for the table of IR violations, gross revenue and net revenue.
5. A reproduction of the committed unconstrained outputs
   (`fee_specification.py` / `fee_specification_net.py`) that shows the old
   0.2% violation at F0 = 0.06 comes from inadmissible r < Theta_r draws, not
   from the admitted domain.

Sources of every constant (fail-closed; nothing derived is typed)
-----------------------------------------------------------------
- `integrations/avalanche/contracts/AVIPValidatorManager.sol`:
  ONE, THETA, CR_INF, S_MIN, THETA_R, F0_STAR (WAD integers).
- `verification/mechanism/fee_specification.py`:
  PI_VAL, OMEGA_MIN, OMEGA_MAX, N_VALIDATORS, RNG_SEED, and the legacy r range
  `rng.uniform(0.0, 3.0)`.
- `verification/baseline_verified/fee_specification_output.txt` and
  `fee_specification_net_output.txt`: the committed legacy outputs the
  reproduction asserts against.

Determinism and scope
---------------------
No network, no clock, no writes. The script is CWD-independent: it locates the
repo with `--repo`, `$DIAMOND_REPO`, or by walking up from its own path. It
prints the exact sample and seed. It computes only; it does not edit the
repository.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from decimal import Decimal
from fractions import Fraction as F
from pathlib import Path

import numpy as np


# --------------------------------------------------------------------------
# Locations and parsing
# --------------------------------------------------------------------------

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
            cand / "integrations" / "avalanche" / "contracts" / "AVIPValidatorManager.sol"
        ).is_file():
            return cand
    fail(
        "repository not found; pass --repo <path> or set DIAMOND_REPO "
        "(need docs/paper/main.tex and AVIPValidatorManager.sol)"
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
    except Exception as exc:  # noqa: BLE001 - fail-closed with the reason
        fail("cannot parse constant {} = {!r} in {}: {}".format(
            name, expr, source, exc))
    integral = int(value)
    if Decimal(integral) != value:
        fail("constant {} = {!r} is not an integer".format(name, expr))
    return integral


def python_constant(text: str, name: str, source: Path) -> F:
    pattern = r"^{}\s*=\s*([0-9][0-9eE_.+\-]*)\s*$".format(re.escape(name))
    match = re.search(pattern, text, re.MULTILINE)
    if not match:
        fail("constant {} not found in {}".format(name, source))
    raw = match.group(1).strip().replace("_", "")
    try:
        return F(raw)
    except Exception as exc:  # noqa: BLE001
        fail("cannot parse constant {} = {!r} in {}: {}".format(
            name, raw, source, exc))
    raise AssertionError("unreachable")


def format_fraction(value: F, digits: int = 6) -> str:
    return "{:.{}f}".format(float(value), digits)


# --------------------------------------------------------------------------
# Model (exact rational arithmetic)
# --------------------------------------------------------------------------

def make_model(repo: Path) -> dict:
    manager_path = repo / "integrations" / "avalanche" / "contracts" / "AVIPValidatorManager.sol"
    fee_path = repo / "verification" / "mechanism" / "fee_specification.py"
    manager_src = read(manager_path)
    fee_src = read(fee_path)

    one_wad = solidity_constant(manager_src, "ONE", manager_path)
    theta_wad = solidity_constant(manager_src, "THETA", manager_path)
    cr_inf_wad = solidity_constant(manager_src, "CR_INF", manager_path)
    s_min_wad = solidity_constant(manager_src, "S_MIN", manager_path)
    theta_r_wad = solidity_constant(manager_src, "THETA_R", manager_path)
    f0_star_wad = solidity_constant(manager_src, "F0_STAR", manager_path)

    pi_val = python_constant(fee_src, "PI_VAL", fee_path)
    omega_min = python_constant(fee_src, "OMEGA_MIN", fee_path)
    omega_max = python_constant(fee_src, "OMEGA_MAX", fee_path)
    n_validators = int(python_constant(fee_src, "N_VALIDATORS", fee_path))
    rng_seed = int(python_constant(fee_src, "RNG_SEED", fee_path))
    var_tech = python_constant(fee_src, "VAR_TECH", fee_path)
    theta_model = python_constant(fee_src, "THETA", fee_path)

    legacy_match = re.search(
        r"norm_Ts\s*=\s*rng\.uniform\(\s*([0-9.]+)\s*,\s*([0-9.]+)", fee_src)
    if not legacy_match:
        fail("legacy r range rng.uniform(0.0, 3.0) not found in {}".format(fee_path))
    legacy_r_max = F(legacy_match.group(2))
    legacy_r_min = F(legacy_match.group(1))

    # Structural assertions: the model constants and the contract agree.
    if one_wad != 10 ** 18:
        fail("ONE is not 1e18: {}".format(one_wad))
    if theta_wad != one_wad:
        fail("THETA is not 1e18: {}".format(theta_wad))
    if cr_inf_wad != 8 * one_wad // 10:
        fail("CR_INF is not 0.8 WAD: {}".format(cr_inf_wad))
    if s_min_wad != theta_wad - cr_inf_wad:
        fail("S_MIN is not THETA - CR_INF: {}".format(s_min_wad))
    if s_min_wad != var_tech * one_wad:
        fail("S_MIN does not match VAR_TECH in fee_specification.py")
    if theta_r_wad != one_wad // 2:
        fail("THETA_R is not 0.5 WAD: {}".format(theta_r_wad))
    if theta_model != F(theta_wad, one_wad):
        fail("fee_specification.THETA does not match manager.THETA")
    if f0_star_wad != 5 * 10 ** 16:
        fail("F0_STAR is not 0.05 WAD: {}".format(f0_star_wad))

    # The manager must reject norms below THETA_R.
    admit_pattern = r"certifiedNorm\s*<\s*THETA_R"
    if not re.search(admit_pattern, manager_src):
        fail("manager source does not contain the certifiedNorm < THETA_R check")

    model = {
        "repo": repo,
        "manager_path": manager_path,
        "fee_path": fee_path,
        "one_wad": one_wad,
        "theta": F(theta_wad, one_wad),
        "cr_inf": F(cr_inf_wad, one_wad),
        "s_min": F(s_min_wad, one_wad),
        "theta_r": F(theta_r_wad, one_wad),
        "f0_star_deployed": F(f0_star_wad, one_wad),
        "f0_star_wad": f0_star_wad,
        "pi_val": pi_val,
        "omega_min": omega_min,
        "omega_max": omega_max,
        "n_validators": n_validators,
        "rng_seed": rng_seed,
        "legacy_r_min": legacy_r_min,
        "legacy_r_max": legacy_r_max,
        "r_max_admissible": F(1),  # upper bound r < 1 (main.tex 4.1; audit P1-08)
    }
    return model


def c_r(model: dict, r: F) -> F:
    return model["cr_inf"] * r / (F(1) + r)


def s_f_star(model: dict, r: F) -> F:
    return max(model["s_min"], model["theta"] - c_r(model, r))


def utility(model: dict, omega: F, r: F, f0: F) -> F:
    return model["pi_val"] - omega * s_f_star(model, r) - f0


def r_min_ir_worst_omega(model: dict, f0: F) -> F | None:
    """Smallest r at which IR holds for omega_max.

    U(omega_max, r) = pi_val - omega_max * S_f*(r) - F0 >= 0. For the
    unfloored branch, S_f*(r) = Theta - C_R(r), so

        C_R(r) = Theta - (pi_val - f0) / omega_max,
        r = C_R / (C_R^inf - C_R).

    Returns None when the floor branch or a fee <= the T=0 limit keeps IR
    non-binding for every finite r.
    """
    target_s = (model["pi_val"] - f0) / model["omega_max"]
    if target_s > model["theta"]:
        return None  # below the unconstrained IR limit: U > 0 even at r = 0
    if target_s == model["theta"]:
        return F(0)
    if target_s <= model["s_min"]:
        return None  # floor branch: C_R(r) cannot fall enough to violate IR
    c_target = model["theta"] - target_s
    if c_target >= model["cr_inf"]:
        return None
    return c_target / (model["cr_inf"] - c_target)


def numpy_utilities(model: dict, omegas: np.ndarray, rs: np.ndarray, f0: float) -> np.ndarray:
    cr = float(model["cr_inf"]) * rs / (1.0 + rs)
    s_f = np.maximum(float(model["s_min"]), float(model["theta"]) - cr)
    return float(model["pi_val"]) - omegas * s_f - f0


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", default=None, help="path to diamond-framework checkout")
    args = parser.parse_args()
    model = make_model(locate_repo(args.repo))

    theta = model["theta"]
    theta_r = model["theta_r"]
    omega_max = model["omega_max"]
    omega_min = model["omega_min"]
    f0_deployed = model["f0_star_deployed"]
    r_max = model["r_max_admissible"]

    f0_unconstrained = model["pi_val"] - omega_max * s_f_star(model, F(0))
    f0_adm = model["pi_val"] - omega_max * s_f_star(model, theta_r)
    f0_adm_wad = int(f0_adm * model["one_wad"] + F(1, 2))

    print("=" * 78)
    print("ADMISSIBLE FEE - IR-SATURATING POSTED PRICE ON r in [Theta_r, 1)")
    print("=" * 78)
    print()
    print("Provenance of the parameters (parsed, not typed):")
    print("  manager: {}".format(model["manager_path"].relative_to(model["repo"])))
    print("    ONE = {}, THETA = {}, CR_INF = {}, S_MIN = {}, THETA_R = {}".format(
        model["one_wad"], int(theta * model["one_wad"]),
        int(model["cr_inf"] * model["one_wad"]),
        int(model["s_min"] * model["one_wad"]),
        int(theta_r * model["one_wad"])))
    print("    F0_STAR (deployed, WAD) = {} = {}".format(
        model["f0_star_wad"], format_fraction(f0_deployed, 4)))
    print("  model:   {}".format(model["fee_path"].relative_to(model["repo"])))
    print("    PI_VAL = {}, OMEGA = [{}, {}], N_VALIDATORS = {}, RNG_SEED = {}".format(
        format_fraction(model["pi_val"], 4),
        format_fraction(omega_min, 4), format_fraction(omega_max, 4),
        model["n_validators"], model["rng_seed"]))
    print("  domain:  r in [Theta_r, 1) = [{}, 1); r < 1 is the upper bound on the certified entry".format(
        format_fraction(theta_r, 4)))
    print("  fee grid: 0.05 (deployed), 0.06, F0*_adm, 1.2 * F0*_adm")
    print("  IR tolerance in the Monte Carlo: U < -1e-9 (same as fee_specification.py)")
    print()

    # ------------------------------------------------------------------
    print("1. UNCONSTRAINED REFERENCE (T = 0, NOT ADMISSIBLE)")
    print("-" * 78)
    print("  manager rejects certifiedNorm < Theta_r = {}; T = 0 is not admitted.".format(
        format_fraction(theta_r, 4)))
    print("  C_R(0) = {}, S_f*(0) = {}".format(
        format_fraction(c_r(model, F(0)), 6), format_fraction(s_f_star(model, F(0)), 6)))
    print("  F0*_uncon = pi_val - omega_max * S_f*(0) = {} = {}".format(
        f0_unconstrained, format_fraction(f0_unconstrained, 6)))
    print("  deployed F0_STAR = {} (equals the unconstrained IR limit)".format(
        format_fraction(f0_deployed, 6)))
    if f0_unconstrained != f0_deployed:
        fail("unconstrained F0* does not equal the deployed F0_STAR")
    print()

    # ------------------------------------------------------------------
    print("2. ADMISSIBLE WORST-CASE TYPE AND OPTIMUM")
    print("-" * 78)
    print("  worst admissible type: (omega_max, r = Theta_r) = ({}, {})".format(
        format_fraction(omega_max, 4), format_fraction(theta_r, 4)))
    print("  C_R(Theta_r) = {} = {}".format(
        c_r(model, theta_r), format_fraction(c_r(model, theta_r), 6)))
    print("  S_f*(Theta_r) = max(S_min, Theta - C_R(Theta_r)) = {} = {}".format(
        s_f_star(model, theta_r), format_fraction(s_f_star(model, theta_r), 6)))
    print("  F0*_adm = pi_val - omega_max * S_f*(Theta_r) = {} = {}".format(
        f0_adm, format_fraction(f0_adm, 9)))
    print("  F0*_adm in WAD (nearest integer) = {} (implementation-plan 5.2.3)".format(
        f0_adm_wad))
    print("  F0*_adm / F0*_uncon = {} = {}x".format(
        f0_adm / f0_unconstrained, format_fraction(f0_adm / f0_unconstrained, 4)))
    print("  deployed 0.05 as fraction of F0*_adm = {} = {}".format(
        f0_deployed / f0_adm, format_fraction(f0_deployed / f0_adm, 4)))
    print("  F0*_adm - 0.05 = {} = {}".format(
        f0_adm - f0_deployed, format_fraction(f0_adm - f0_deployed, 6)))
    print()

    # ------------------------------------------------------------------
    print("3. EXACT IR THRESHOLD AND MARGIN OVER THE ADMITTED DOMAIN")
    print("-" * 78)
    print("  For omega = omega_max, U >= 0 iff r >= r_min_IR(F0); at r = Theta_r")
    print("  the admissible fee maxima are F0*_adm = {}.".format(format_fraction(f0_adm, 6)))
    print()
    fees = [
        ("deployed", f0_deployed),
        ("stress 0.06", F(6, 100)),
        ("F0*_adm", f0_adm),
        ("1.2 * F0*_adm", f0_adm * F(12, 10)),
    ]
    print("  {:>14} {:>12} {:>13} {:>14} {:>18}".format(
        "F0", "F0 value", "r_min_IR", "r_min>=Theta_r", "U(omega_max,Theta_r)"))
    print("  " + "-" * 76)
    for label, f0 in fees:
        r_min = r_min_ir_worst_omega(model, f0)
        if r_min is None:
            r_min_s = "none"
            admitted = "yes (all r)"
        else:
            r_min_s = format_fraction(r_min, 6)
            admitted = "yes" if r_min <= theta_r else "no"
        u_worst = utility(model, omega_max, theta_r, f0)
        print("  {:>14} {:>12} {:>13} {:>14} {:>18}".format(
            label, format_fraction(f0, 6), r_min_s, admitted,
            format_fraction(u_worst, 9)))
    print()
    print("  At F0 = 0.06 the worst-case type (omega=0.10, r=0.5) has U = +{};".format(
        format_fraction(utility(model, omega_max, theta_r, F(6, 100)), 6)))
    print("  the unfloored IR boundary is r = 1/7 = 0.142857, below Theta_r = 0.5.")
    print("  At F0 = 0.06, r < 1/7 would violate IR; no admitted type has r < 0.5.")
    print()

    # ------------------------------------------------------------------
    print("4. MONTE CARLO ON THE ADMITTED DOMAIN")
    print("-" * 78)
    n = model["n_validators"]
    rng = np.random.default_rng(model["rng_seed"])
    omegas = rng.uniform(float(omega_min), float(omega_max), size=n)
    rs = rng.uniform(float(theta_r), float(r_max), size=n)
    print("  N_VALIDATORS = {}, RNG_SEED = {}".format(n, model["rng_seed"]))
    print("  omega ~ Uniform[{}, {}]".format(format_fraction(omega_min, 2),
                                             format_fraction(omega_max, 2)))
    print("  r     ~ Uniform[{}, 1)  (admitted domain)".format(
        format_fraction(theta_r, 2)))
    print()
    print("  Fee table (tab:fee-ir): fraction U<0, gross and net revenue")
    print("  {:>9} {:>10} {:>12} {:>10} {:>12} {:>11}".format(
        "F0", "U_min", "excluded", "frac U<0", "gross", "net"))
    print("  " + "-" * 72)
    table_rows = []
    for label, f0 in fees:
        vals = numpy_utilities(model, omegas, rs, float(f0))
        excluded = int((vals < -1e-9).sum())
        frac = excluded / n
        gross = f0 * n
        net = f0 * (n - excluded)
        table_rows.append((label, f0, vals, excluded, frac, gross, net))
        print("  {:>9} {:>10} {:>12} {:>10} {:>12} {:>11}".format(
            format_fraction(f0, 5), format_fraction(F(float(vals.min())), 6),
            excluded, format_fraction(F(excluded, n), 4),
            format_fraction(gross, 2), format_fraction(net, 2)))
    print()
    print("  Sample utility statistics at F0 = F0*_adm:")
    u_opt = numpy_utilities(model, omegas, rs, float(f0_adm))
    print("    U_min = {}, U_mean = {}, U_max = {}, fraction U>=0 = {}".format(
        format_fraction(F(float(u_opt.min())), 6),
        format_fraction(F(float(u_opt.mean())), 6),
        format_fraction(F(float(u_opt.max())), 6),
        format_fraction(F(int((u_opt >= -1e-9).sum()), n), 4)))
    print("  Sample utility statistics at the deployed F0 = 0.05:")
    u_dep = numpy_utilities(model, omegas, rs, float(f0_deployed))
    print("    U_min = {}, U_mean = {}, U_max = {}, fraction U>=0 = {}".format(
        format_fraction(F(float(u_dep.min())), 6),
        format_fraction(F(float(u_dep.mean())), 6),
        format_fraction(F(float(u_dep.max())), 6),
        format_fraction(F(int((u_dep >= -1e-9).sum()), n), 4)))
    print()

    # ------------------------------------------------------------------
    print("5. LEGACY REPRODUCTION (UNCONSTRAINED DOMAIN r ~ Uniform[0, 3])")
    print("-" * 78)
    rng_legacy = np.random.default_rng(model["rng_seed"])
    omegas_legacy = rng_legacy.uniform(float(omega_min), float(omega_max), size=n)
    rs_legacy = rng_legacy.uniform(float(model["legacy_r_min"]),
                                   float(model["legacy_r_max"]), size=n)
    u_leg_dep = numpy_utilities(model, omegas_legacy, rs_legacy, float(f0_deployed))
    u_leg_stress = numpy_utilities(model, omegas_legacy, rs_legacy, 0.06)
    print("  same draw order and seed as fee_specification.py; r ~ Uniform[{}, {}]".format(
        format_fraction(model["legacy_r_min"], 1),
        format_fraction(model["legacy_r_max"], 1)))
    print("  F0 = 0.05: U_min = {}, U_mean = {}, U_max = {}, U>=0 fraction = {}".format(
        format_fraction(F(float(u_leg_dep.min())), 6),
        format_fraction(F(float(u_leg_dep.mean())), 6),
        format_fraction(F(float(u_leg_dep.max())), 6),
        format_fraction(F(int((u_leg_dep >= -1e-9).sum()), n), 4)))
    n_exc_leg = int((u_leg_stress < -1e-9).sum())
    print("  F0 = 0.06: U_min = {}, excluded = {}, frac U<0 = {}, net = {}".format(
        format_fraction(F(float(u_leg_stress.min())), 6), n_exc_leg,
        format_fraction(F(n_exc_leg, n), 4),
        format_fraction(F(6, 100) * (n - n_exc_leg), 2)))
    print("  -> the old 0.2% violations at F0 = 0.06 are draws with r < 1/7,")
    print("     which the manager does not admit (Theta_r = 0.5).")
    print()

    # ------------------------------------------------------------------
    print("=" * 78)
    print("VERIFICATION")
    print("=" * 78)
    print()
    print("  {:>56} = {:<12} (expected)".format(
        "F0*_uncon", format_fraction(f0_unconstrained, 4)))
    print("  {:>56} = {:<12} (expected 0.076667)".format(
        "F0*_adm", format_fraction(f0_adm, 6)))
    print("  {:>56} = {:<12} (expected 0.0500)".format(
        "deployed F0_STAR", format_fraction(f0_deployed, 4)))
    print("  {:>56} = {:<12} (expected 0.016667)".format(
        "U(omega_max, Theta_r) at F0 = 0.06",
        format_fraction(utility(model, omega_max, theta_r, F(6, 100)), 6)))
    print("  {:>56} = {:<12} (expected 0.026667)".format(
        "U(omega_max, Theta_r) at F0 = 0.05",
        format_fraction(utility(model, omega_max, theta_r, f0_deployed), 6)))
    print("  {:>56} = {:<12} (expected 0)".format(
        "U(omega_max, Theta_r) at F0 = F0*_adm",
        format_fraction(utility(model, omega_max, theta_r, f0_adm), 6)))
    print("  {:>56} = {:<12} (expected 0.0000)".format(
        "MC fraction U < 0 at F0 = 0.06",
        format_fraction(table_rows[1][4], 4)))
    print("  {:>56} = {:<12} (expected 59.88 / 60.00, 2 excluded)".format(
        "legacy F0 = 0.06", format_fraction(F(6, 100) * (n - n_exc_leg), 2)))
    print()

    # Exact assertions.
    assert f0_unconstrained == F(1, 20), "unconstrained F0* drifted"
    assert f0_adm == F(23, 300), "admissible F0* drifted"
    assert c_r(model, theta_r) == F(4, 15), "C_R(Theta_r) drifted"
    assert s_f_star(model, theta_r) == F(11, 15), "S_f*(Theta_r) drifted"
    assert f0_adm_wad == 76666666666666667
    assert utility(model, omega_max, theta_r, f0_adm) == 0
    assert utility(model, omega_max, theta_r, F(6, 100)) == F(1, 60)
    assert utility(model, omega_max, theta_r, f0_deployed) == F(2, 75)
    assert r_min_ir_worst_omega(model, F(6, 100)) == F(1, 7)
    assert r_min_ir_worst_omega(model, f0_adm) == theta_r
    assert r_min_ir_worst_omega(model, f0_deployed) == 0
    assert r_min_ir_worst_omega(model, f0_adm * F(12, 10)) > r_max

    # MC assertions.
    row_by_label = {row[0]: row for row in table_rows}
    assert row_by_label["stress 0.06"][3] == 0, "IR violated at F0 = 0.06 on admitted types"
    assert row_by_label["F0*_adm"][3] == 0, "IR violated at F0 = F0*_adm on admitted types"
    assert row_by_label["deployed"][3] == 0, "IR violated at F0 = 0.05 on admitted types"
    assert row_by_label["1.2 * F0*_adm"][3] > 0, "stress row above optimum should violate IR"
    assert float(u_opt.min()) > 0.0, "sample U_min at F0*_adm should be positive"
    assert float(u_opt.min()) < float(u_dep.min()), "0.05 should raise utilities over F0*_adm"

    # Legacy reproduction assertions against the committed outputs.
    legacy_fee = read(model["repo"] / "verification" / "baseline_verified"
                      / "fee_specification_output.txt")
    legacy_net = read(model["repo"] / "verification" / "baseline_verified"
                      / "fee_specification_net_output.txt")
    for needle in ("U min  = 0.009747", "U max  = 0.095891",
                   "U mean = 0.069152", "F0* (fee uniforme optimo) = 0.0500"):
        if needle not in legacy_fee:
            fail("committed legacy fee output lacks {!r}".format(needle))
    if "0.0600          1000           2          60.00         59.88     0.0020" not in legacy_net:
        fail("committed legacy net-revenue output lacks the 0.0600 row")
    assert format_fraction(F(float(u_leg_dep.min())), 6) == "0.009747"
    assert format_fraction(F(float(u_leg_dep.max())), 6) == "0.095891"
    assert format_fraction(F(float(u_leg_dep.mean())), 6) == "0.069152"
    assert n_exc_leg == 2
    assert format_fraction(F(float(u_leg_stress.min())), 6) == "-0.000253"

    print("All assertions passed (exact rational arithmetic + seeded MC; legacy outputs matched).")


if __name__ == "__main__":
    main()
