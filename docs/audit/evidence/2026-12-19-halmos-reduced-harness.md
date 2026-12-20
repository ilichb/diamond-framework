# Halmos reduced harness — committed script rerun at depth 2

**Date:** 2026-12-19 (local America/Caracas).
**Script:** `docs/audit/evidence/2026-12-19-halmos-reduced-harness.sh`.
**Command:** `bash docs/audit/evidence/2026-12-19-halmos-reduced-harness.sh`
(the script defaults to `DEPTH=2`, `--loop 1`, `--solver z3`).
**Stdout:** `2026-12-19-halmos-reduced-depth2.stdout.txt`.
**Stderr:** `2026-12-19-halmos-reduced-depth2.stderr.txt`.
**Exit:** 0.

## Result

```text
[PASS] invariant_everyValidatorIsBacked() (paths: 3078, time: 235.86s, bounds: [])
Symbolic test result: 1 passed; 0 failed; time: 236.14s
```

- Property: `invariant_everyValidatorIsBacked`; for the modeled actor,
  `vault.isBacked(actor)` i.e. `escrowed(actor) >= manager.stakeOf(actor)`,
  bounded to sequences of at most two actions (depth 2).
- The script invokes only this invariant (`--function invariant_everyValidatorIsBacked`).
- The earlier committed run of the one-actor model was **3,253 paths, 285.73 s**
  (`2026-12-18-halmos-1actor.stdout.txt`; noted in `2026-12-18-halmos.md`). This
  rerun therefore reproduces the **PASS verdict**, not the exact path count or
  wall time. Halmos path counts were already observed to vary across runs
  (3,203 -> 3,253 in the earlier record); the committed harness is the source for
  this rerun.
- `bounds: []` is Halmos's list of dynamic parameters, not a loop-bound proof.
  The run is bounded by `--invariant-depth 2` and `--loop 1`.
- A TIMEOUT is a solver non-answer, not a counterexample. Interactions between
  actors are outside the one-actor model.

## Diff copy-vs-original

`2026-12-19-halmos-reduced-harness.diff` (two replacements only):

```diff
-        for (uint256 i = 0; i < 5; i++) {
-            address a = makeAddr(string.concat("actor", vm.toString(i)));
+        for (uint256 i = 0; i < 1; i++) {
+            address a = address(uint160(0x1000 + i));
```

No repository test or contract is modified; the script copies
`integrations/avalanche` to a temporary directory.
