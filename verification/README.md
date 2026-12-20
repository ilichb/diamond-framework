# Verification Suite

This directory contains the scripts that verify every quantitative
claim in the Diamond Framework paper.

## Structure

- `stochastics/` — Reputation dynamics (positivity, MFPT, stationarity).
- `mechanism/` — Frobenius counterexample, fee specification, M-05 attack
  model (deterrence versus detection latency).
- `zk/` — Constraint counts, soundness of the threshold circuit, and the
  threshold-to-stake quantization of the allocation rule.
- `rmt/` — Spectral calibration for collusion detection.
- `tensor/` — Tucker compression analysis.
- `data-layer/` — Fraud proof incentive equilibrium.
- `bootstrap/` — Genesis transition and reputation models.
- `fuji/` — Gas of the Fuji deployment (chain 43113), read from the pinned
  broadcast receipts, and C-Chain block time, read from the pinned 100-block
  fixture.

Three shell helpers orchestrate and check the suite; they are not part of the
numbered claims: `run_all.sh` (harness), `audit-gate.sh` (guards G1..G11) and
`fase0_anchor.sh` (Fase 0 anchor generator — `--check` re-derives the anchor
into a temporary directory and diffs it against the committed one). A fourth
helper, `verification/eip_cost_check.py`, is the script behind guard G7: it
recomputes the EIP gas cost recorded as F-017 and exits 0. A fifth,
`verification/deposit_check.py`, contrasts the Zenodo deposits with
`CITATION.cff` and `.zenodo.json` (version, DOI, md5, relations); it is a
diagnostic, not part of the numbered suite. It exits 1 while the Zenodo
relations remain unreconciled; that is the expected signal, not a suite failure.
That is why
`find verification -maxdepth 2 -name '*.py'` counts 43 while the catalogue lists
41 — neither extra `.py` writes an output (see
`docs/audit/post-closure-audit.md:136`).

## Running

    pip install -r requirements.txt
    python3 stochastics/sim_positivity.py
    python3 stochastics/stationary_stats.py
    python3 stochastics/mfpt_bound_explicit.py
    python3 stochastics/dt_convergence.py
    python3 stochastics/censoring_test.py
    python3 stochastics/mfpt_jump_diffusion.py
    python3 stochastics/cr_ide_solver.py
    python3 mechanism/frobenius_counterexample.py
    python3 mechanism/fee_specification.py
    python3 mechanism/fee_specification_net.py
    python3 mechanism/admissible_fee.py
    python3 mechanism/financial_floor_sensitivity.py
    python3 mechanism/m05_attack_model.py
    python3 mechanism/freshness_budget.py
    python3 zk/constraint_count_check.py
    python3 zk/soundness_zk_check.py
    python3 zk/threshold_quantization.py
    python3 zk/succinctness_comparison.py
    python3 rmt/sim_laplacian.py
    python3 rmt/calibration_modularity.py
    python3 rmt/calibration_heavy_tail.py
    python3 rmt/clique_spectra.py
    python3 rmt/clique_spectra_seeds.py
    python3 rmt/asym_weights.py
    python3 rmt/wilson_intervals.py
    python3 rmt/recalibrate_top.py
    python3 rmt/max_statistic.py
    python3 rmt/q99_standard_error.py
    python3 rmt/bipartite_power.py
    python3 rmt/heavy_tail_n5000.py
    python3 rmt/heavy_tail_scaled_clique.py
    python3 tensor/tucker_analysis.py
    python3 data-layer/simulate_data_layer_v3.py
    python3 data-layer/attacker_profit_analytical.py
    python3 bootstrap/compare_reputation_models.py
    python3 bootstrap/sweep_net_gain.py
    python3 bootstrap/simulate_bootstrap_net_gain.py
    python3 bootstrap/r_std_specification.py
    python3 bootstrap/compare_reputation_models_reference.py
    python3 fuji/read_fuji_gas.py
    python3 fuji/measure_block_time.py

`fuji/read_fuji_gas.py` is the Fuji-deployment gas reader. It is one of two
catalogued scripts that read data files: the three pinned broadcast JSONs in
`integrations/avalanche/scripts/fuji_20261018/`. It writes the same table to
stdout (captured by the harness) and to
`verification/baseline_verified/fuji_gas_output.txt`.

`fuji/measure_block_time.py` reads the pinned 100-block fixture
`fuji/fixtures/block_times_59670000_59670099.json` and writes the same
statistics to stdout and to
`verification/baseline_verified/fuji_block_time_output.txt`. With `--live` it
can query Alchemy, falling back to the fixture; the harness never uses
`--live`.

## Runtime

The table below is the one quoted in the paper's §9.2: measured on the
reference 2020-era desktop, single core, and indicative. It is *not* a
description of what the current suite costs. The measured runtimes are not
transcribed here — the harness writes them to `verification/baseline_verified/manifest.txt`,
which is committed in git but is not one of the eleven files in the anchor:

    ver=verification/baseline_verified          # OUT_DIR of run_all.sh (durable run)
    awk 'NR>1{printf "%-34s %9.2f\n", $1,$3}' $ver/manifest.txt | sort -k2 -nr | head
    awk 'NR>1{s+=$3} END{printf "total %.1f s\n", s}' $ver/manifest.txt    # total 2558.2 s (41 scripts, 2026-12-20)

Drift against the table is real, and mostly toward being faster:
`recalibrate_top.py` ~10 min → 59.75 s, `calibration_modularity.py` ~400 s
→ 76.42 s, `clique_spectra.py` ~17 s → 0.16 s. What has not changed is
where the cost sits: the two heavy-tail scripts are 75.4% of the total
(`heavy_tail_n5000.py` 1051.10 s, `heavy_tail_scaled_clique.py` 878.59 s,
which parallelises as the table notes).

| Script | Reference desktop, single core (paper §9.2) |
|--------|------|
| recalibrate_top.py | ~10 min |
| max_statistic.py | ~2 min |
| bipartite_power.py | ~3 min |
| heavy_tail_n5000.py | ~15 min |
| heavy_tail_scaled_clique.py | ~24 min single-core (~5 min on 6 cores) |
| q99_standard_error.py | < 1 s |
| measure_block_time.py | < 1 s |
| sim_positivity.py | ~34 s |
| calibration_modularity.py | ~400 s |
| calibration_heavy_tail.py | ~60 s |
| dt_convergence.py | ~130 s |
| censoring_test.py | ~17 s |
| mfpt_jump_diffusion.py | ~90 s |
| clique_spectra.py | ~17 s |
| clique_spectra_seeds.py | ~21 s |
| asym_weights.py | < 1 s |
| wilson_intervals.py | < 1 s |
| stationary_stats.py | ~12 s |
| r_std_specification.py | ~5 s |
| cr_ide_solver.py | < 1 s |
| All others | < 5 s each |

Scripts are CWD-independent. `fuji/read_fuji_gas.py` and
`fuji/measure_block_time.py` are the only catalogued scripts that read data
files (the three pinned Fuji broadcast JSONs and the pinned 100-block fixture)
and the only ones that write one
(`verification/baseline_verified/fuji_gas_output.txt` and
`verification/baseline_verified/fuji_block_time_output.txt`); the harness
captures their stdout as `read_fuji_gas_output.txt` and
`measure_block_time_output.txt`, so the anchored output carries the same
tables. The remaining `.py` files under `verification/`
(`find verification -maxdepth 2 -name '*.py'`) neither read nor write data
files, except `deposit_check.py`, which queries the Zenodo API and writes
nothing — the `results/*.csv` rules in `.gitignore` are preventive, not a
description of outputs that exist.

## Reproducibility

All scripts use numpy.random.default_rng with declared seeds. Monte
Carlo sample sizes are declared at the top of each file. Tail
quantiles require N >= 100 / alpha for reliable estimation.

The determinism log covers 35 of the earlier 38 catalogued outputs: the three
`COMPARED 35` lines predate `m05_attack_model.py`, `read_fuji_gas.py` and
`measure_block_time.py`. On 2026-12-17 those three outputs were re-run in a
clean clone and compared byte-for-byte against `verification/baseline_verified/`:
all three matched (0 differences; SHA-256 in
`docs/audit/evidence/2026-12-17-determinism-gap2.md`). Together with the
historical 35 comparisons, all 38 historical outputs reproduce. The three new scripts are covered by the current 41-output comparison. On 2026-12-17 the harness
was extended (`run_all.sh --compare`) and G3 now requires
`COMPARED 41 DIFFERENCES 0` in addition to `DRIFT=0`; the full 16-suite Foundry
run gives 355 passed / 0 skipped with `FUJI_RPC_URL` and 354/0/1 offline.
The 2026-11-02 historical reproduction with `requirements.lock` compared all 38 with
`cmp` (0 differences). The earlier 35/38 coverage limit is closed; the current 41-output
comparison is recorded in `verification/fase1_determinism_evidence.txt` and will be
re-anchored as part of v0.3.1.

## Archive

The `*/archive/` subdirectories contain scripts that are
preserved for historical reference but superseded by canonical
versions. Their outputs are stored under `*/results/archive/`,
parallel to the canonical outputs in `*/results/`.
- `bootstrap/archive/simulate_bootstrap.py` (superseded by
  `bootstrap/simulate_bootstrap_net_gain.py`)
- `data-layer/archive/simulate_data_layer.py` and
  `simulate_data_layer_v2.py` (superseded by
  `data-layer/simulate_data_layer_v3.py`)
- `rmt/archive/` (early RMT versions)
- `stochastics/archive/mfpt_bound.py` (superseded by
  `stochastics/mfpt_bound_explicit.py`)

The archived scripts are not part of the verification suite and
their outputs are not reported in the paper.
