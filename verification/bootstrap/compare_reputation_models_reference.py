#!/usr/bin/env python3
"""
compare_reputation_models_reference.py — Selection-and-reference comparison of
the six candidate bootstrap gain rules at the declared operating point.

Context (audit P0-04).  Two committed scripts describe the bootstrap models but
disagree on parameters, model set and implied statistic:

  * verification/bootstrap/compare_reputation_models.py
      six gain rules, activity LogNormal(0, 0.7) at entry + log-AR(1)
      (persistence 0.95, innovation sd 0.1), net_gain MU_NET = 0.05 (mu/g = 5),
      single seed 42.  Prints corr(a, R) = 0.7599 for net_gain and
      0.0816..0.1128 for the other five rules.
  * verification/bootstrap/simulate_bootstrap_net_gain.py
      net_gain only, activity 1.0 at genesis and LogNormal(0, 0.5) at entry,
      fixed after entry (no AR(1)), g = 0.01, delta = 0.015 (mu/g = 1.5),
      seed 42.  Does not print corr(a, R); under its process the seed-42
      correlation is 0.981538.

This script closes the gap without changing either historical script:

  1. REPRODUCTION. Runs both historical configurations and asserts that the
     reimplementation reproduces the committed outputs
     (compare_reputation_models_output.txt, simulate_bootstrap_net_gain_output.txt,
     sweep_net_gain_output.txt, r_std_specification_output.txt).
  2. CONSISTENT COMPARISON. Evaluates all six rules under BOTH declared
     activity processes at the reference operating point g = 0.01,
     delta = 0.015, over N_SEEDS = 100 seeds (42..141). For every rule it
     reports the mean activity-reputation correlation, its across-seed 95%
     interval, the seed-42 value, and the standard selection diagnostics
     (R_std, Gini, S_f reduction, R mean/max).
  3. CRITERIA. Applies the four diagnostic predicates of
     compare_reputation_models.py to the 100-seed means.

Properties: deterministic (fixed seeds 42..141), no network, no clock, no disk
I/O, CWD-independent, depends only on NumPy. Runtime ~5 s on one core.

The two activity processes are NOT interchangeable and are kept separate:
  * "selection": LogNormal(0, 0.7) at entry for genesis and entrants, then a
    log-space AR(1) with persistence 0.95 and innovation sd 0.1 (persistent
    activity shocks). This is the process of compare_reputation_models.py and
    sweep_net_gain.py.
  * "reference": 1.0 at genesis, LogNormal(0, 0.5) for entrants, constant
    after entry. This is the process of simulate_bootstrap_net_gain.py.

Implementation note: activity does not depend on the gain rule and consumes no
RNG in the gain step, so each (process, seed) activity history is generated
once and reused by the six rules. This is bit-identical to running each rule
independently and keeps the 100-seed comparison fast.
"""

import numpy as np

# ---------------------------------------------------------------------------
# Declared parameters (identical to the committed scripts unless noted)
# ---------------------------------------------------------------------------
N_EPOCHS = 500
N_MAX = 100
N_INIT = 10
ENTRY_RATE = 0.03
THETA = 1.0
VAR_TECH = 0.2
G_GAIN = 0.01          # common gain scale k = g
DELTA_REF = 0.015      # reference net_gain decay (mu/g = 1.5)
MU_HISTORICAL = 0.05   # compare_reputation_models.py MU_NET (mu/g = 5)
RNG_SEED = 42
N_SEEDS = 100          # seeds 42..141

# Per-model constants (identical to compare_reputation_models.py)
K_MICHAELIS = 1.0
GAMMA_POWER = 0.5
A_MIN_THRESHOLD = 0.5

# Activity processes
SEL_SIGMA = 0.7
SEL_PERSISTENCE = 0.95
SEL_INNOV_SD = 0.1
REF_SIGMA = 0.5
REF_GENESIS_ACTIVITY = 1.0

MODELS = ["lineal", "decreciente", "net_gain", "michaelis", "power", "threshold"]
LABEL = {
    "lineal": "lineal (saturating)",
    "decreciente": "decreciente",
    "net_gain": "net_gain",
    "michaelis": "michaelis",
    "power": "power",
    "threshold": "threshold",
}


# ---------------------------------------------------------------------------
# Helpers (same definitions as the committed scripts)
# ---------------------------------------------------------------------------
def gini(x):
    """Gini coefficient of a non-negative array."""
    if len(x) == 0 or x.sum() == 0:
        return 0.0
    x_sorted = np.sort(x)
    n = len(x_sorted)
    cum = np.cumsum(x_sorted)
    return (n + 1 - 2 * cum.sum() / cum[-1]) / n


def c_r(R):
    """Bootstrap collateral function C_R(R) = 0.8 R/(1+R)."""
    return 0.8 * R / (1.0 + R)


def gain_rule(model, R, a, active, mu):
    """Delta R for one epoch. `mu` is used only by net_gain."""
    act = active.astype(float)
    if model == "lineal":
        return G_GAIN * a * (1.0 - R) * act
    if model == "decreciente":
        return G_GAIN * a * (1.0 - R) ** 2 * act
    if model == "net_gain":
        return (G_GAIN * a * (1.0 - R) - mu * R) * act
    if model == "michaelis":
        return G_GAIN * a * (1.0 - R) / (K_MICHAELIS + a) * act
    if model == "power":
        return G_GAIN * (a ** GAMMA_POWER) * (1.0 - R) * act
    if model == "threshold":
        return G_GAIN * np.maximum(0.0, a - A_MIN_THRESHOLD) * (1.0 - R) * act
    raise ValueError(model)


def activity_history(process, seed):
    """Return the list of (activity, active) arrays for epochs 1..N_EPOCHS."""
    rng = np.random.default_rng(seed)
    activity = np.zeros(N_MAX)
    active = np.zeros(N_MAX, dtype=bool)
    active[:N_INIT] = True

    if process == "reference":
        activity[:N_INIT] = REF_GENESIS_ACTIVITY
        sigma = REF_SIGMA
        persistence = 0.0
    elif process == "selection":
        activity[:N_INIT] = rng.lognormal(0.0, SEL_SIGMA, size=N_INIT)
        sigma = SEL_SIGMA
        persistence = SEL_PERSISTENCE
    else:
        raise ValueError(process)

    history = []
    for _ in range(1, N_EPOCHS + 1):
        n_slots = N_MAX - int(active.sum())
        n_new = rng.binomial(n_slots, ENTRY_RATE)
        if n_new > 0:
            new_idx = np.where(~active)[0][:n_new]
            active[new_idx] = True
            activity[new_idx] = rng.lognormal(0.0, sigma, size=n_new)
        if persistence > 0.0:
            log_a = np.log(np.maximum(activity, 1e-9))
            noise = rng.normal(0.0, SEL_INNOV_SD, size=N_MAX)
            activity = np.where(active, np.exp(persistence * log_a + noise), activity)
        history.append((activity.copy(), active.copy()))
    return history


def metrics_from_history(model, history, mu):
    """Run one gain rule over a shared activity history; return final metrics."""
    R = np.zeros(N_MAX)
    for activity, active in history:
        R = np.clip(R + gain_rule(model, R, activity, active, mu), 0.0, 1.0)
    active_R = R[active]
    active_a = activity[active]
    if active_R.sum() > 0 and active_R.std() > 0:
        corr = float(np.corrcoef(active_a, active_R)[0, 1])
    else:
        corr = 0.0
    s_f = np.maximum(VAR_TECH, THETA - c_r(active_R))
    return {
        "corr": corr,
        "R_mean": float(active_R.mean()),
        "R_std": float(active_R.std(ddof=0)),
        "R_max": float(active_R.max()),
        "R_min": float(active_R.min()),
        "gini": gini(active_R),
        "s_f_mean": float(s_f.mean()),
        "s_f_median": float(np.median(s_f)),
        "s_f_reduction": float(1.0 - np.median(s_f) / THETA),
    }


def simulate(model, process, seed, mu):
    """One bootstrap run; returns final-epoch metrics over active validators."""
    return metrics_from_history(model, activity_history(process, seed), mu)


def collect(models, process, mu, n_seeds=N_SEEDS, seed0=RNG_SEED):
    """Return {model: [per-seed metrics]} for seeds seed0..seed0+n_seeds-1."""
    per_model = {m: [] for m in models}
    for i in range(n_seeds):
        history = activity_history(process, seed0 + i)
        for m in models:
            per_model[m].append(metrics_from_history(m, history, mu))
    return per_model


def fmt_ci(vals, z=1.96):
    arr = np.array(vals, dtype=float)
    m = float(arr.mean())
    sd = float(arr.std(ddof=1))
    se = sd / np.sqrt(len(arr))
    return m, sd, se, m - z * se, m + z * se


# ---------------------------------------------------------------------------
# Section 1 — reproduction of the committed outputs
# ---------------------------------------------------------------------------
def reproduction():
    print("=" * 78)
    print("1. REPRODUCTION OF THE COMMITTED OUTPUTS")
    print("=" * 78)
    print()
    print("1a. compare_reputation_models.py configuration")
    print("    process=selection (sigma_a=0.7, log-AR(1)=0.95), mu=0.05,")
    print("    seed 42, six models. Expected: committed output file.")
    expected_compare = {
        "lineal":      dict(corr=0.1128, R_mean=0.9926, R_std=0.0040, gini=0.0021, s_f_reduction=0.3987),
        "decreciente": dict(corr=0.1015, R_mean=0.8329, R_std=0.0146, gini=0.0098, s_f_reduction=0.3638),
        "net_gain":    dict(corr=0.7599, R_mean=0.1638, R_std=0.0282, gini=0.0982, s_f_reduction=0.1122),
        "michaelis":   dict(corr=0.0816, R_mean=0.9053, R_std=0.0166, gini=0.0100, s_f_reduction=0.3805),
        "power":       dict(corr=0.0914, R_mean=0.9914, R_std=0.0033, gini=0.0017, s_f_reduction=0.3984),
        "threshold":   dict(corr=0.1076, R_mean=0.9227, R_std=0.0349, gini=0.0206, s_f_reduction=0.3855),
    }
    hist42 = activity_history("selection", RNG_SEED)
    print(f"    {'model':<12} {'corr':>8} {'R_mean':>8} {'R_std':>8} {'Gini':>8} {'S_f_red':>8} {'match':>6}")
    for m in MODELS:
        r = metrics_from_history(m, hist42, MU_HISTORICAL)
        exp = expected_compare[m]
        ok = all(abs(r[k] - exp[k]) < 5e-5 for k in exp)
        print(f"    {m:<12} {r['corr']:>8.4f} {r['R_mean']:>8.4f} {r['R_std']:>8.4f} "
              f"{r['gini']:>8.4f} {r['s_f_reduction']:>8.4f} {'OK' if ok else 'FAIL':>6}")
        assert ok, f"reproduction mismatch for {m}: {r} vs {exp}"
    print("    -> matches compare_reputation_models_output.txt at 4 decimals: OK")
    print()

    print("1b. simulate_bootstrap_net_gain.py configuration (net_gain)")
    print("    process=reference (sigma_a=0.5, fixed activity after entry),")
    print("    g=0.01, delta=0.015, seed 42. Expected: committed output file.")
    ref = simulate("net_gain", "reference", RNG_SEED, DELTA_REF)
    exp_ref = dict(R_mean=0.3936, gini=0.1283, s_f_mean=0.7764,
                   s_f_median=0.7714, R_max=0.5976)
    print(f"    corr(a,R) = {ref['corr']:.6f}   (not printed by the committed script)")
    print(f"    R_mean    = {ref['R_mean']:.6f}   (committed: 0.3936)")
    print(f"    R_std     = {ref['R_std']:.6f}   (not printed by the committed script)")
    print(f"    Gini      = {ref['gini']:.6f}   (committed: 0.1283)")
    print(f"    S_f mean  = {ref['s_f_mean']:.6f}   (committed: 0.7764)")
    print(f"    R_max     = {ref['R_max']:.6f}   (committed: 0.5976)")
    for k, v in exp_ref.items():
        assert abs(ref[k] - v) < 5e-5, f"reference mismatch {k}: {ref[k]} vs {v}"
    print("    -> matches simulate_bootstrap_net_gain_output.txt at 4 decimals: OK")
    print()

    print("1c. sweep_net_gain.py configuration (net_gain at delta/g=1.5)")
    print("    process=selection, g=0.01, mu=0.015, seeds 42..46 (N_SEEDS=5).")
    runs = [simulate("net_gain", "selection", RNG_SEED + i, DELTA_REF) for i in range(5)]
    per_seed_rstd = [r["R_std"] for r in runs]
    exp_rstd = [0.039299, 0.042856, 0.041621, 0.044937, 0.043284]
    mean = {k: float(np.mean([r[k] for r in runs])) for k in runs[0]}
    print(f"    per-seed R_std = {[round(v, 6) for v in per_seed_rstd]}")
    print(f"    expected       = {exp_rstd}   (r_std_specification_output.txt)")
    for a, b in zip(per_seed_rstd, exp_rstd):
        assert abs(a - b) < 1e-6, (a, b)
    print(f"    5-seed mean: corr={mean['corr']:.4f} (committed 0.6352), "
          f"R_mean={mean['R_mean']:.4f} (0.4061), R_std={mean['R_std']:.4f} (0.0424), "
          f"Gini={mean['gini']:.4f} (0.0586), S_f_red={mean['s_f_reduction']:.4f} (0.2303)")
    assert abs(mean["corr"] - 0.6352) < 5e-5
    assert abs(mean["R_std"] - 0.0424) < 5e-5
    print("    -> matches sweep_net_gain_output.txt at 4 decimals: OK")
    print()
    return ref


# ---------------------------------------------------------------------------
# Section 2 — consistent six-rule comparison at the reference operating point
# ---------------------------------------------------------------------------
def comparison():
    print("=" * 78)
    print("2. CONSISTENT SIX-RULE COMPARISON AT THE REFERENCE OPERATING POINT")
    print("=" * 78)
    print()
    print(f"    g={G_GAIN}, delta={DELTA_REF} (delta/g={DELTA_REF / G_GAIN:.2f}), "
          f"N_MAX={N_MAX}, N_INIT={N_INIT}, T={N_EPOCHS}, entry={ENTRY_RATE}")
    print(f"    N_SEEDS={N_SEEDS}, seeds={RNG_SEED}..{RNG_SEED + N_SEEDS - 1}, "
          f"CI95 = mean +/- 1.96*SE across seeds (ddof=1)")
    print()
    results = {}
    for process in ["selection", "reference"]:
        print("-" * 78)
        if process == "selection":
            print("PROCESS = selection  (activity LogNormal(0,0.7) at entry + log-AR(1) 0.95)")
        else:
            print("PROCESS = reference  (genesis a=1.0, entrants LogNormal(0,0.5), fixed after entry)")
        print("-" * 78)
        print(f"{'model':<21} {'corr_mean':>9} {'CI95':>19} {'corr_s42':>8} "
              f"{'R_std':>7} {'Gini':>7} {'S_f_red':>8} {'R_mean':>7} {'R_max':>7}")
        runs = collect(MODELS, process, DELTA_REF)
        results[process] = {}
        for m in MODELS:
            corr = [r["corr"] for r in runs[m]]
            m_corr, sd, se, lo, hi = fmt_ci(corr)
            agg = {k: float(np.mean([r[k] for r in runs[m]])) for k in runs[m][0]}
            results[process][m] = dict(
                corr_mean=m_corr, corr_sd=sd, corr_se=se, corr_lo=lo, corr_hi=hi,
                corr_seed42=float(runs[m][0]["corr"]), **agg)
            print(f"{LABEL[m]:<21} {m_corr:>9.4f} [{lo:>7.4f},{hi:>7.4f}] "
                  f"{results[process][m]['corr_seed42']:>8.4f} "
                  f"{agg['R_std']:>7.4f} {agg['gini']:>7.4f} "
                  f"{agg['s_f_reduction']:>8.4f} {agg['R_mean']:>7.4f} {agg['R_max']:>7.4f}")
        print()
    return results


# ---------------------------------------------------------------------------
# Section 3 — diagnostic criteria of compare_reputation_models.py
# ---------------------------------------------------------------------------
def criteria(results):
    print("=" * 78)
    print("3. FOUR DIAGNOSTIC PREDICATES OF compare_reputation_models.py")
    print("=" * 78)
    print()
    print("    R_std > 0.05; Gini < 0.30; S_f_reduction > 0.10; corr(a,R) > 0.50")
    print("    evaluated on the 100-seed means at g=0.01, delta=0.015.")
    print()
    for process in ["selection", "reference"]:
        print(f"    process={process}")
        for m in MODELS:
            r = results[process][m]
            c1 = r["R_std"] > 0.05
            c2 = r["gini"] < 0.30
            c3 = r["s_f_reduction"] > 0.10
            c4 = r["corr_mean"] > 0.5
            passes = sum([c1, c2, c3, c4])
            print(f"      {m:<12} R_std={'Y' if c1 else 'N'} Gini={'Y' if c2 else 'N'} "
                  f"S_f_red={'Y' if c3 else 'N'} corr={'Y' if c4 else 'N'} "
                  f"-> {passes}/4")
        print()


# ---------------------------------------------------------------------------
# Section 4 — exact summary for the paper / registry
# ---------------------------------------------------------------------------
def summary(results, ref):
    print("=" * 78)
    print("4. SUMMARY (exact values for the correction dossier)")
    print("=" * 78)
    print()
    sel = results["selection"]
    rf = results["reference"]
    print("    Where the old figures come from:")
    print("      0.7599 = compare_reputation_models.py, net_gain, selection process,")
    print("               MU_NET=0.05 (mu/g=5), seed 42 (R_std=0.0282).")
    print("      0.0816..0.1128 = the other five rules in the same run:")
    print("               michaelis 0.0816, power 0.0914, decreciente 0.1015,")
    print("               threshold 0.1076, lineal 0.1128.")
    print()
    print("    Reference bootstrap process (simulate_bootstrap_net_gain.py),")
    print("    g=0.01, delta=0.015, seed 42:")
    print(f"      corr(a,R) = {ref['corr']:.6f}   (100-seed mean {rf['net_gain']['corr_mean']:.4f}, "
          f"CI95 [{rf['net_gain']['corr_lo']:.4f},{rf['net_gain']['corr_hi']:.4f}])")
    print("      the other five rules, 100-seed means: " +
          ", ".join(f"{m} {rf[m]['corr_mean']:.4f}" for m in MODELS if m != "net_gain"))
    print()
    print("    Selection experiment at the reference operating point (g=0.01,")
    print("    delta=0.015), 100-seed means:")
    for m in MODELS:
        print(f"      {LABEL[m]:<21} corr={sel[m]['corr_mean']:.4f} "
              f"CI95 [{sel[m]['corr_lo']:.4f},{sel[m]['corr_hi']:.4f}] "
              f"seed42={sel[m]['corr_seed42']:.4f}"
              + ("   <-- only rule above 0.5" if m == "net_gain" else ""))
    print()
    print("    Note: net_gain R_std (selection, 100-seed mean) = "
          f"{sel['net_gain']['R_std']:.4f}, below the script's 0.05 heuristic;")
    print("    the 5-seed sweep value is 0.0424. The heuristic is not the declared")
    print("    selection rule.")
    print()


def main():
    print("=" * 78)
    print("BOOTSTRAP REPUTATION MODEL COMPARISON — REFERENCE & SELECTION PROCESSES")
    print("=" * 78)
    print()
    print(f"RNG_SEED={RNG_SEED}, N_SEEDS={N_SEEDS} (seeds {RNG_SEED}..{RNG_SEED + N_SEEDS - 1}), "
          f"N_EPOCHS={N_EPOCHS}, N_MAX={N_MAX}, N_INIT={N_INIT}")
    print(f"ENTRY_RATE={ENTRY_RATE}, THETA={THETA}, VAR_TECH={VAR_TECH}, "
          f"G_GAIN={G_GAIN}, DELTA_REF={DELTA_REF}")
    print(f"selection process: sigma={SEL_SIGMA}, persistence={SEL_PERSISTENCE}, "
          f"innovation_sd={SEL_INNOV_SD}")
    print(f"reference process: genesis_activity={REF_GENESIS_ACTIVITY}, "
          f"entrant_sigma={REF_SIGMA}, no AR(1)")
    print(f"model constants: K={K_MICHAELIS}, gamma={GAMMA_POWER}, a_min={A_MIN_THRESHOLD}")
    print()
    ref = reproduction()
    results = comparison()
    criteria(results)
    summary(results, ref)
    print("=" * 78)
    print("END")
    print("=" * 78)


if __name__ == "__main__":
    main()
