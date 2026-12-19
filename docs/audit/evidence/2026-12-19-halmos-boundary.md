# Halmos boundary table — actors × invariant depth (2026-12-19)

**Scope:** `AVIPInvariantsKeep`, `--function invariant_everyValidatorIsBacked`,
`--loop 1`, Z3, temporary copies of the repo at `4f774cc`/`audit/gap01-numbers`.
**Budget:** 30 minutes per cell. 1 actor/depth 2 is the previously committed
bounded PASS. No further long runs after this table.

| Actors | Depth | Verdict | Paths | Time | Note |
|---:|---:|---|---:|---:|---|
| 1 | 1 | **PASS** | 62 | 7.39 s | new, `HALMOS_EXIT=0` |
| 1 | 2 | **PASS** | 3,253 | 285.73 s | committed evidence, `bounds: []` |
| 2 | 1 | **TIMEOUT** (Halmos internal) | 351 | 307.83 s | no counterexample; 0 passed/1 failed due timeout |
| 2 | 2 | **no verdict** | — | ~32 min | operator stop at budget; no PASS/FAIL |
| 3 | 1 | **TIMEOUT** (Halmos internal) | 401 | 309.33 s | no counterexample; 0 passed/1 failed due timeout |
| 3 | 2 | **no verdict** | — | ~31 min | operator stop at budget; no PASS/FAIL |
| 5 | 2 | **no verdict** | — | >1 h | previous run, stopped; open |

The run at 2 actors/depth 1 emits `[TIMEOUT]` and Halmos prints “0 passed; 1 failed”
because its solver timeout is counted as a failed symbolic test. It is **not** a
counterexample; no `Counterexample` line was emitted. The loop-bound warning is
present for the timeout cells. Raw stdout files are alongside this table as
`2026-12-19-halmos-boundary-*.stdout.txt`.

**Reading:** Halmos passes the one-actor abstraction at both depths but does not
finish at two actors within the solver/time budget. The table is a boundary of
the tool/model, not a security proof. The five-actor branch remains open.
