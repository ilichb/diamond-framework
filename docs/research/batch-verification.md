# T2c — Batch verification prototype: K M4d proofs in one call

**Status:** research prototype; not part of the delivered admission path; no contract change.
**Last reviewed:** 2026-12-22
**Code:** [`experiments/batch-verify/`](experiments/batch-verify/) — isolated Foundry project, reads the repo's `Groth16Verifier`, `Bn254` and M4d fixtures; does **not** modify production contracts or the 355-test suite.
**Related:** [T2 cost model](zk-economics.md) · [T2b inclusion design](inclusion-admission-design.md) · [research agenda T2](README.md#t2--the-zk-value-case-versus-inclusion-proofs)

## 1. What was built

A `BatchGroth16Verifier` that verifies **K M4d Groth16 proofs** under the installed key in one transaction. It combines the proofs with a Fiat–Shamir challenge (`r_i` derived from all proofs, inputs, chain id and verifier address, reduced modulo the BN254 group order) and checks:

```text
prod_i e(-r_i A_i, B_i) * e((sum r_i) alpha, beta) * e(sum r_i vk_x_i, gamma) * e(sum r_i C_i, delta) = 1
```

That is **K + 3 pairings** instead of 4K, with at most one `ecPairing` call. The prototype reads the key through the verifier's getters (`alpha1`, `beta2`, `gamma2`, `delta2`, `icAt`) so the gas **includes** the getter cost that a production batch verifier would inline. It uses `viaIR = true` because of stack depth; the same project's single `verify` measures **340,262 gas**, versus the production non-viaIR 306,253 gas (+11%), so the **absolute** gas is not directly comparable to the paper; the **relative** batch/per-proof comparison and the O(K) scaling are.

Tests (`forge test -vv`):

- `test_batchAcceptsKProofs`: K = 1…8 valid.
- `test_batchRejectsOneInvalidProof`: one valid-curve proof for the wrong statement → batch returns false.
- `test_gasScaling`: K ∈ {1,2,4,8,16,17,32,64}; `single verify` measured in the same build.

## 2. Measured gas

`Foundry 1.5.1`, Solc 0.8.33, `viaIR`, `optimizer=false`; raw output in [`experiments/batch-verify/output.txt`](experiments/batch-verify/output.txt), table in [`gas_table.csv`](experiments/batch-verify/gas_table.csv):

| K proofs | Batch gas | Gas / proof | Batch vs single (per proof) | Per proof / inclusion 15,072 |
|---:|---:|---:|---:|---:|
| 1 | 383,935 | 383,935 | 0.89× | 25.47× |
| 2 | 506,310 | 253,156 | 1.34× | 16.80× |
| 4 | 768,202 | 192,051 | 1.77× | 12.74× |
| 8 | 1,292,537 | 161,568 | 2.11× | 10.72× |
| 16 | 2,343,421 | 146,464 | 2.32× | 9.72× |
| 17 | 2,475,558 | 145,621 | 2.34× | 9.66× |
| 32 | 4,455,228 | 139,227 | 2.44× | 9.24× |
| 64 | 8,713,001 | 136,141 | 2.50× | 9.03× |

## 3. What the measurement says

1. **Batch verification is useful but linear.** It amortises the fixed `e(alpha,beta)` term, the key loads and the single precompile base cost; per-proof gas falls from 340,262 (individual) to 136,141 at K=64, a **2.50×** improvement. It is still **~9× the all-in inclusion cost** (15,072) at K=64, and every extra proof adds roughly 133k gas. It cannot reach inclusion by scaling K.
2. **This is not recursive aggregation.** The on-chain proof material is still K proofs (K × 256 B; calldata excluded from the EVM gas above; at 16 gas/non-zero byte, 4,096 gas/proof must be added on a real transaction). True recursion would produce **one** constant-size proof; that requires a recursive prover/verifier. The BN254/Grumpkin 2-cycle is real (a Grumpkin outer circuit has scalar field `F_p`, native for the BN254 verifier), but no pairing/verifier gadget, prover or ceremony exists in this repository; a non-native or cycle-friendly alternative is also a new build. See [recursion-feasibility.md](recursion-feasibility.md).
3. **The T2 recursion break-even (K ≥ 17 at 250k) remains unvalidated.** Batch verification at K=17 costs 2,475,558 gas, not 250k. The 250k figure is a paper estimate for a recursive SNARK, not a batch; this prototype does not demonstrate it.
4. **The ZK premium is not earned on gas for per-entry admission.** Even with batch verification, per-proof gas remains ~9× inclusion. A recursive construction could only reverse that if its measured **one-proof** cost plus proving time is below the inclusion cost; the estimate still puts the crossover at K ≥ 17 and the proving time is unmeasured.
5. **Privacy is not tested here.** The current tensor is public and M4d publishes `T(i)`; batch verification does not hide anything. A privacy use case needs a new statement with hidden inputs and a concrete adversary.

## 4. Decision (T2/B)

- **Do not adopt batch verification as the admission path on gas grounds.** It reduces the per-proof cost by 2.5× but remains above inclusion by ~9× and is linear in K.
- **Do not claim the recursive premium is established.** Build a real recursive proof prototype (one proof for K validators) and measure proof generation, verification, key/ceremony and auditor scope before comparing it with inclusion; otherwise keep inclusion as the cheaper per-entry path (Option A) and M4d as the delivered path (no change).
- **If privacy is pursued**, start from a statement whose witness is not public and a fee rule that does not require revealing `T(i)`; that is a protocol/economic change, not a batch or recursion experiment.

## 5. Limits and non-claims

- The prototype is isolated under `docs/research/`; it is not audited, not deployed, and not part of the 355-test Foundry suite.
- `viaIR` changes codegen; single `verify` here is 340,262 gas vs 306,253 in production (+11%). Relative comparisons are valid; absolute numbers are not the production figure. A production batch verifier should compile without viaIR, inline the key, and be re-measured.
- The Fiat–Shamir challenge is a prototype; production batch verification needs a sound challenge strategy (random beacon or transcript binding) and a proof that batching cannot be used to accept an invalid proof. The test covers one invalid-statement case, not a general soundness proof.
- The batch gas excludes transaction calldata and L1 fees; the inclusion gas includes caller overhead in the p12 measurement. The comparison is therefore conservative toward inclusion (adding calldata makes batch worse).
- No recursive proof, privacy circuit, or ceremony is implemented here.

## 6. Reproduction

```bash
cd docs/research/experiments/batch-verify
forge test -vv          # 3 tests; gas table in the test_gasScaling logs
```
