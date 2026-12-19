# Halmos boundary table — actors × invariant depth (2026-12-19)

**Scope:** `AVIPInvariantsKeep`, `--function invariant_everyValidatorIsBacked`,
`--loop 1`, Z3 (Yices only in the 5×2 Yices attempt), temporary copies of the repo
at `4f774cc`/`audit/gap01-numbers`.
**Budget:** 30 minutes per cell for the boundary cells; the higher-limit 2×1 cell
used a 1200 s wall timeout. 1 actor/depth 2 is the previously committed bounded
PASS. The table includes exact solver parameters and the higher-limit cell.

| Actors | Depth | Solver | Verdict | Paths | Time | Note |
|---:|---:|---|---|---:|---:|---|
| 1 | 1 | S1 | **PASS** | 62 | 7.39 s | new, `HALMOS_EXIT=0` |
| 1 | 2 | S0 | **PASS** | 3,253 | 285.73 s | committed evidence 2026-12-18; no loop-bound warning |
| 2 | 1 | S1 | **TIMEOUT** (Halmos internal) | 351 | 307.83 s | no counterexample; 0 passed/1 failed due timeout; loop-bound warning |
| 2 | 2 | S1 | **no verdict** | — | ~32 min | operator stop at budget; no PASS/FAIL |
| 3 | 1 | S2 | **TIMEOUT** (Halmos internal) | 401 | 309.33 s | no counterexample; 0 passed/1 failed due timeout; loop-bound warning |
| 3 | 2 | S2 | **no verdict** | — | ~31 min | operator stop at budget; no PASS/FAIL |
| 5 | 2 | S3 | **no verdict** | — | >1 h | three attempts, all stopped; open |
| 2 | 1 | S4 | **TIMEOUT** (external wall, no Halmos verdict) | — | 1200 s (wall) | 4 solver `returncode=-15` lines; no PASS/FAIL/TIMEOUT line |
| 2 | 1 | S5 | **TIMEOUT** (external wall, no Halmos verdict) | — | 1200 s (wall) | assertion 900s only; default branching 1ms; 4 `returncode=-15`; no verdict |

### Solver parameters (exact)

The flags are not echoed by Halmos stdout; these are the values recorded in the
launch commands. All cells share the base flags (D = invariant depth; actor count
is set in the temporary copy of `AVIPInvariants.t.sol`):

```bash
~/.local/bin/halmos --contract AVIPInvariantsKeep \
  --function invariant_everyValidatorIsBacked \
  --invariant-depth D --loop 1 ...
```

| Label | Cells | Exact solver flags | Wrapper / budget |
|---|---|---|---|
| S0 | 1×2 | `--solver z3`; no explicit threads/timeouts | no external timeout; completed in 285.73 s |
| S1 | 1×1, 2×1, 2×2 | `--solver z3 --solver-threads 2`; no explicit timeout flags | `timeout 1800s`; 2×2 stopped by operator at ~32 min |
| S2 | 3×1, 3×2 | `--solver z3 --solver-threads 3`; no explicit timeout flags | `timeout 1800s`; 3×2 stopped by operator at ~31 min |
| S3 | 5×2 | z3 and yices with defaults; lead run `--solver z3 --solver-threads 6` | z3/yices stopped at 40.93/34.70 min; lead run stopped >1 h |
| S4 | 2×1 higher | `--solver z3 --solver-timeout-assertion 900s --solver-timeout-branching 60s --solver-threads 6` | `timeout 1200s` |
| S5 | 2×1 higher assertion-only | `--solver z3 --solver-timeout-assertion 900s --solver-threads 6` (branching default 1ms) | `timeout 1200s` |

Where no timeout flag is passed, Halmos 0.3.3 defaults are
`--solver-timeout-assertion 60s` and `--solver-timeout-branching 1ms`;
`--solver-threads` defaults to the number of CPUs. S1 and S2 set threads explicitly
(2 and 3); S4 sets all three values explicitly. The higher-limit run started at
`2026-12-19T14:41:34Z` and the wall `timeout 1200s` stopped it at
`2026-12-19T15:01:34Z`.

The run at 2 actors/depth 1 emits `[TIMEOUT]` and Halmos prints “0 passed; 1 failed”
because its solver timeout is counted as a failed symbolic test. It is **not** a
counterexample; no `Counterexample` line was emitted. The loop-bound warning
(`paths have not been fully explored due to the loop unrolling bound: 1`) is
present for the 2×1 and 3×1 timeout cells. `bounds: [...]` in Halmos 0.3.3 lists
dynamic parameters, not bounded loops; loop truncation is reported by that explicit
warning.

For the higher-limit cell, the logs contain no `[PASS]`, `[FAIL]` or `[TIMEOUT]`
line, no `Symbolic test result`, and no `END_UTC`/`HALMOS_EXIT` line: the wall
wrapper killed the run, and the output shows four `solver_output.returncode=-15`
lines. It is a wall timeout, not a Halmos verdict. Raw stdout of the higher cell is
`2026-12-19-halmos-2x1-higher.stdout.txt` (stderr: `.stderr.txt`). Raw stdout of the
other cells is `2026-12-19-halmos-boundary-*.stdout.txt`. The higher stderr contains
only forge compilation/lint warnings, with no solver error line.

Relative to S1, S4 changes three solver parameters at once (assertion timeout,
branching timeout and threads); it does not isolate which one limits the run.

**Reading:** Halmos passes the one-actor abstraction at both depths but does not
finish at two actors within the solver/time budget. The higher limits did not
change that within 1200 s. The table is a boundary of the tool/model, not a security
proof. The five-actor branch remains open.

S5 was a follow-up isolation of S4: only the assertion timeout was raised (900 s); branching stayed at the Halmos default 1 ms. It also ended by the 1200 s external wall without a Halmos PASS/FAIL/TIMEOUT line. Output: `2026-12-19-halmos-2x1-higher-assertion.stdout.txt`.
