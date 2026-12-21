#!/usr/bin/env python3
"""
positivity_feller_sweep.py — diagnostic for P0-03 / main.tex:1326.

Purpose
-------
The paper's stability paragraph says: "0 of 100,000 trajectories leave the
positive domain for any parameter choice that satisfies Feller", citing
verification/stochastics/sim_positivity.py. This script checks what the
committed simulation can and cannot establish.

It reproduces, without modifying the repository:
  (1) the exact update logic of verification/stochastics/sim_positivity.py
      (additive and multiplicative jump schemes, same seed 42, same parameter
      set as the committed output), so the committed baseline is matched;
  (2) the pre-clip Euler negative rate of the multiplicative branch, which
      the committed script hides by clipping R to >= 0 before testing R < 0;
  (3) a Feller-satisfying parameter sweep (both schemes), with N and seeds
      declared per configuration, plus a dt-sensitivity check.

The script is deterministic: fixed seeds, no clock, no entropy, no disk I/O.
Run: PYTHONDONTWRITEBYTECODE=1 python3 positivity_feller_sweep.py
"""
import numpy as np

RNG_SEED = 42
Y_LOW, Y_HIGH = 0.5, 1.0


# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
# Canonical parameter set of verification/stochastics/sim_positivity.py.
CANONICAL = dict(
    name="canonical (sim_positivity.py)",
    alpha=0.5, Rbar=1.0, sigma0=0.8, lam=0.8, jump_mean=0.15,
    R0=0.3, T=5.0, dt=0.001, n_paths=100_000,
)

# Feller-satisfying sweep. Every set has 2*alpha*Rbar >= sigma0^2.
# N=20,000, T=2.0, dt=0.001 (declared in output); one fresh RNG per (config, scheme).
SWEEP = [
    dict(name="S1 Feller ratio 1.5625, lambda=0.8, R0=0.3",
         alpha=0.5, Rbar=1.0, sigma0=0.8, lam=0.8, jump_mean=0.15,
         R0=0.3, T=2.0, dt=0.001),
    dict(name="S2 Feller ratio 1.5625, lambda=0.0, R0=0.3",
         alpha=0.5, Rbar=1.0, sigma0=0.8, lam=0.0, jump_mean=0.15,
         R0=0.3, T=2.0, dt=0.001),
    dict(name="S3 Feller ratio 4.0000, lambda=0.8, R0=0.3",
         alpha=0.5, Rbar=1.0, sigma0=0.5, lam=0.8, jump_mean=0.15,
         R0=0.3, T=2.0, dt=0.001),
    dict(name="S4 Feller ratio 1.0000 (equality), lambda=0.8, R0=0.3",
         alpha=0.5, Rbar=1.0, sigma0=1.0, lam=0.8, jump_mean=0.15,
         R0=0.3, T=2.0, dt=0.001),
    dict(name="S5 Feller ratio 16.0000, lambda=0.8, R0=0.3",
         alpha=2.0, Rbar=1.0, sigma0=0.5, lam=0.8, jump_mean=0.15,
         R0=0.3, T=2.0, dt=0.001),
    dict(name="S6 Feller ratio 1.2500 (near), lambda=0.8, R0=0.2",
         alpha=0.1, Rbar=1.0, sigma0=0.4, lam=0.8, jump_mean=0.15,
         R0=0.2, T=2.0, dt=0.001),
    dict(name="S7 Feller ratio 2.0000, lambda=0.8, R0=0.05",
         alpha=0.5, Rbar=2.0, sigma0=1.0, lam=0.8, jump_mean=0.15,
         R0=0.05, T=2.0, dt=0.001),
    dict(name="S8 Feller ratio 1.5625, lambda=0.8, R0=1.0",
         alpha=0.5, Rbar=1.0, sigma0=0.8, lam=0.8, jump_mean=0.15,
         R0=1.0, T=2.0, dt=0.001),
]

# dt sensitivity: low R0 makes discretization violations visible; T=2.0, N=20,000.
DT_CONFIG = dict(
    alpha=0.5, Rbar=1.0, sigma0=0.8, lam=0.8, jump_mean=0.15,
    R0=0.05, T=2.0, n_paths=20_000,
)
DT_GRID = [0.005, 0.001, 0.0002]


# ---------------------------------------------------------------------------
# Update logic copied from sim_positivity.py, with counters added
# ---------------------------------------------------------------------------
def simulate_additive(alpha, Rbar, sigma0, lam, jump_mean, R0, T, dt,
                      n_paths, rng):
    """Exact copy of sim_positivity.py::simulate_additive."""
    n_steps = int(T / dt)
    R = np.full(n_paths, R0)
    went_negative = np.zeros(n_paths, dtype=bool)
    min_R = R.copy()
    for _ in range(n_steps):
        alive = ~went_negative
        if not alive.any():
            break
        Rpos = np.clip(R, 0, None)
        dW = rng.normal(0, np.sqrt(dt), size=n_paths)
        drift = alpha * (Rbar - R) * dt
        diff = sigma0 * np.sqrt(Rpos) * dW
        n_jumps = rng.poisson(lam * dt, size=n_paths)
        jump_sizes = np.zeros(n_paths)
        has_jump = n_jumps > 0
        if has_jump.any():
            jump_sizes[has_jump] = -rng.exponential(
                jump_mean, size=has_jump.sum()
            ) * n_jumps[has_jump]
        R_new = R + drift + diff + jump_sizes
        went_negative |= (R_new < 0) & alive
        R = R_new
        min_R = np.minimum(min_R, R)
    return dict(frac_negative=float(went_negative.mean()),
                min_R=float(min_R.min()))


def simulate_multiplicative(alpha, Rbar, sigma0, lam, R0, T, dt,
                            n_paths, rng):
    """Exact copy of sim_positivity.py::simulate_multiplicative, plus a
    pre-clip counter.  The committed function clips R_new to >= 0 and then
    reports (min_R < 0).mean(), which is identically 0."""
    n_steps = int(T / dt)
    R = np.full(n_paths, R0)
    min_R = R.copy()          # post-clip minimum, as in the committed script
    preclip_negative = np.zeros(n_paths, dtype=bool)
    min_raw = np.inf
    for _ in range(n_steps):
        Rpos = np.clip(R, 0, None)
        dW = rng.normal(0, np.sqrt(dt), size=n_paths)
        drift = alpha * (Rbar - R) * dt
        diff = sigma0 * np.sqrt(Rpos) * dW
        raw = R + drift + diff
        preclip_negative |= (raw < 0)
        min_raw = min(min_raw, float(raw.min()))
        n_jumps = rng.poisson(lam * dt, size=n_paths)
        has_jump = n_jumps > 0
        R_new = np.clip(raw, 0, None)
        if has_jump.any():
            y = rng.uniform(Y_LOW, Y_HIGH,
                            size=has_jump.sum()) ** n_jumps[has_jump]
            R_new[has_jump] = R_new[has_jump] * y
        R = R_new
        min_R = np.minimum(min_R, R)
    return dict(frac_negative_clipped=float((min_R < 0).mean()),
                frac_negative_preclip=float(preclip_negative.mean()),
                min_raw=float(min_raw),
                min_R_after_clip=float(min_R.min()))


def feller_margin(c):
    return 2.0 * c["alpha"] * c["Rbar"] - c["sigma0"] ** 2


def feller_ratio(c):
    return 2.0 * c["alpha"] * c["Rbar"] / c["sigma0"] ** 2


def print_header():
    print("=" * 106)
    print("POSITIVITY DIAGNOSTIC — P0-03 / main.tex:1326")
    print("=" * 106)
    print()
    print("Source of update logic: verification/stochastics/sim_positivity.py")
    print("Jump support in the multiplicative simulation: y ~ U(0.5, 1.0)")
    print("Deterministic: no clock, no entropy, no disk I/O; seeds printed below.")
    print("The analytic statement concerns the continuous-time process, not a")
    print("clipped Euler discretization.")
    print()


def print_baseline():
    print("=" * 106)
    print("1. BASELINE REPRODUCTION (canonical set; shared RNG sequence as in sim_positivity.py)")
    print("=" * 106)
    c = CANONICAL
    print(f"Parameters: alpha={c['alpha']}, Rbar={c['Rbar']}, sigma0={c['sigma0']}, "
          f"lambda={c['lam']}, jump_mean={c['jump_mean']}, R0={c['R0']}, "
          f"T={c['T']}, dt={c['dt']}, paths={c['n_paths']}, seed={RNG_SEED}")
    print(f"Feller condition: 2*alpha*Rbar = {2*c['alpha']*c['Rbar']:.4f} >= "
          f"sigma0^2 = {c['sigma0']**2:.4f}; ratio = {feller_ratio(c):.4f}, "
          f"margin = {feller_margin(c):+.4f}")
    rng = np.random.default_rng(RNG_SEED)  # same shared sequence as sim_positivity.py
    add = simulate_additive(**{k: c[k] for k in
                               ("alpha", "Rbar", "sigma0", "lam", "jump_mean",
                                "R0", "T", "dt", "n_paths")}, rng=rng)
    mul = simulate_multiplicative(**{k: c[k] for k in
                                     ("alpha", "Rbar", "sigma0", "lam",
                                      "R0", "T", "dt", "n_paths")}, rng=rng)
    print(f"Additive (committed logic):        {add['frac_negative']:.4%} paths touch R<0 "
          f"(min R = {add['min_R']:.6f})")
    print(f"Multiplicative (committed logic):  {mul['frac_negative_clipped']:.6f}% paths touch R<0 "
          f"(min R after clip = {mul['min_R_after_clip']:.6f})")
    print(f"Multiplicative (pre-clip raw step): {mul['frac_negative_preclip']:.4%} paths have "
          f"R + drift + diff < 0 before the clip (min raw = {mul['min_raw']:.6f})")
    print()
    print("Reading: the additive branch tests R_new < 0 BEFORE clipping, while the")
    print("multiplicative branch clips R_new to >= 0 and then tests min_R < 0.")
    print("The reported 0.0000% is therefore enforced by the clip; it is not a")
    print("pathwise positivity measurement of the continuous-time process.")
    print()


def print_sweep():
    print("=" * 106)
    print("2. FELLER-SATISFYING SWEEP (fresh RNG per (config, scheme), seed=42)")
    print("=" * 106)
    print("N = 20000 paths per scheme, T = 2.0, dt = 0.001 (T=5.0 for canonical).")
    print("All configurations satisfy 2*alpha*Rbar >= sigma0^2.")
    print()
    print(f"{'config':<46} {'Feller':>8} {'add_neg':>10} {'mul_clip':>10} "
          f"{'mul_pre':>10} {'min_raw':>11}")
    print("-" * 106)
    for c in SWEEP:
        rng_a = np.random.default_rng(RNG_SEED)
        rng_m = np.random.default_rng(RNG_SEED)
        kwargs = {k: c[k] for k in ("alpha", "Rbar", "sigma0", "lam",
                                    "jump_mean", "R0", "T", "dt")}
        add = simulate_additive(**kwargs, n_paths=20_000, rng=rng_a)
        mul = simulate_multiplicative(**{k: kwargs[k] for k in
                                         ("alpha", "Rbar", "sigma0", "lam",
                                          "R0", "T", "dt")},
                                      n_paths=20_000, rng=rng_m)
        print(f"{c['name']:<46} {feller_ratio(c):>8.4f} "
              f"{add['frac_negative']:>10.4%} {mul['frac_negative_clipped']:>10.4%} "
              f"{mul['frac_negative_preclip']:>10.4%} {mul['min_raw']:>11.6f}")
    print()
    print("Reading: for every Feller-satisfying set, the clipped multiplicative")
    print("metric is 0.0000% by construction. The pre-clip Euler rate varies by")
    print("parameter set and is not a property of the continuous-time SDE.")
    print()


def print_dt_sensitivity():
    print("=" * 106)
    print("3. dt-SENSITIVITY OF THE PRE-CLIP EULER VIOLATIONS (multiplicative scheme)")
    print("=" * 106)
    c = DT_CONFIG
    print(f"Parameters: alpha={c['alpha']}, Rbar={c['Rbar']}, sigma0={c['sigma0']}, "
          f"lambda={c['lam']}, R0={c['R0']}, T={c['T']}, "
          f"paths={c['n_paths']}, seed={RNG_SEED}")
    print(f"Feller ratio = {feller_ratio(c):.4f}, margin = {feller_margin(c):+.4f}")
    print()
    print(f"{'dt':>10} {'steps':>8} {'mul_preclip':>13} {'mul_clipped':>13} "
          f"{'min_raw':>12}")
    print("-" * 106)
    for dt in DT_GRID:
        rng = np.random.default_rng(RNG_SEED)
        mul = simulate_multiplicative(c["alpha"], c["Rbar"], c["sigma0"],
                                      c["lam"], c["R0"], c["T"], dt,
                                      c["n_paths"], rng)
        print(f"{dt:>10.5f} {int(c['T']/dt):>8d} "
              f"{mul['frac_negative_preclip']:>13.4%} "
              f"{mul['frac_negative_clipped']:>13.4%} "
              f"{mul['min_raw']:>12.6f}")
    print()
    print("Reading: the pre-clip rate decreases as dt -> 0, consistent with a")
    print("discretization artifact rather than a failure of the specification.")
    print("A clipped metric cannot be used to support a universal pathwise claim.")
    print()


def print_conclusion():
    print("=" * 106)
    print("CONCLUSION")
    print("=" * 106)
    print("1. The committed simulation cannot establish '0 of 100,000 paths leave")
    print("   the positive domain for any Feller parameter': the multiplicative")
    print("   branch clips to zero before the test, the run uses one parameter set,")
    print("   and the script's own docstring says the parameters are an example,")
    print("   not the real system parameters.")
    print("2. The universal positive-domain statement is analytic: for the")
    print("   finite-activity (compound-Poisson) multiplicative specification, under")
    print("   the Feller condition 2*alpha*Rbar >= sigma0^2 the CIR component stays")
    print("   in (0,inf), and a multiplicative jump with y in (0,1] maps (0,inf)")
    print("   into (0,inf); with R(0)>0 the process is strictly positive a.s.")
    print("   This does not follow from, and is not tested by, the clipped Euler run.")
    print("3. A sweep of the clipped metric is uninformative: it returns 0.0000% for")
    print("   every set by construction. If empirical support is wanted, the")
    print("   discretization must be positivity-preserving (or pre-clip violations")
    print("   reported as discretization error), and multiple parameter sets must")
    print("   be declared with N and seeds.")
    print()


def main():
    print_header()
    print_baseline()
    print_sweep()
    print_dt_sensitivity()
    print_conclusion()


if __name__ == "__main__":
    main()
