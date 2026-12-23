# T2 — Does ZK pay for itself? Groth16 admission vs keccak inclusion

**Status:** **T2 closeout proposal for per-entry admission (2026-12-22; DEC-13 pending owner confirmation)** — see [T2-closeout.md](T2-closeout.md).

**Status:** research result; not a paper claim; no contract change.
**Last reviewed:** 2026-12-22
**Experiment:** [`experiments/zk_vs_inclusion.py`](experiments/zk_vs_inclusion.py) → [`zk_vs_inclusion_output.txt`](experiments/zk_vs_inclusion_output.txt)
**Related:** [research agenda](README.md#t2--the-zk-value-case-versus-inclusion-proofs) · [roadmap W3](../roadmap.md#w3--production-cryptography-and-external-security-audit) · [paper §4.5/§10](../paper/main.tex)

## Result in one paragraph

For **per-validator admission**, the delivered Groth16 path is not the cheapest mechanism. Verifying the installed M4d proof with `verifyThreshold` costs **306,253 gas cold / 247,211 warm**; a `keccak` inclusion proof through `AVIPRegistry.verifyEntry` costs **≤6,990 gas** of contract execution and **15,072 gas all-in per inclusion** in a batch. That is **20.3× cold / 16.4× warm** at verification level. End-to-end, if an inclusion proof replaced the verification inside the same manager path and the measured manager overhead (89,002 gas) were held constant, the comparison is **395,255 vs ~104,074 gas (3.8×)**: the manager work, not the proof check, is now the larger term. The ZK case therefore has to come from something inclusion cannot provide — aggregation/recursion, privacy with hidden inputs, or another statement — and none of those is measured today.

The paper already says this: §4.5 explicitly states that a keccak inclusion proof is cheaper than the Groth16 path (at most 6,990 gas for the contract's own execution, 15,072 all-in in a batch) and that the succinctness comparison is against **transmitting the whole tensor**, not against inclusion. This experiment turns that statement into a reproducible cost model and a decision rule.

## 1. Evidence inputs

The script reads and cross-checks these committed values (it fails if they disappear or disagree):

| Input | Value | Source |
|---|---:|---|
| M4d constraints | 4,827 | [M4d constraints](../audit/evidence/2026-12-17-m4d-constraints.md) |
| `verifyThreshold` with installed M4d key, cold | 306,253 gas | [M4d gas README](../audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md); [paper](../paper/main.tex) |
| `verifyThreshold`, warm | 247,211 gas | same |
| `verify` only (no manager/registry) | 234,284 gas | same |
| Keccak inclusion, contract execution depth 9 | ≤6,990 gas | [p12 memo](../architecture/p12-freshness-binding.md) |
| Keccak inclusion, all-in marginal in a batch | 15,072 gas | same |
| `manager.admit` cold (M4d) | 395,255 gas | [M4d gas README](../audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md) |
| Manager overhead (`admit − verifyThreshold`) | 89,002 gas | same |
| Recursive-SNARK estimate | ~250,000 gas | [paper §4.5](../paper/main.tex) — **estimate, unmeasured; not used by the delivered design** |
| Whole-tensor ingest (for context) | 684,064 gas | [paper §4.5](../paper/main.tex) |

The `verifyThreshold` gas is a property of **verification with a key**, not of a particular circuit size; the 4,827-constraint count and the 306,253 gas are different facts. The cold/warm figures are from the committed local Foundry test (`M4dRealKey.t.sol`); the inclusion figures are from a temporary Foundry probe deleted after measurement (the evidence and decomposition are committed in the p12 memo). Neither is an end-to-end transaction with real calldata or L1 fees.

## 2. Results

### 2.1 Verification-only

| Comparison | Ratio |
|---|---:|
| cold `verifyThreshold` / inclusion all-in | **20.32×** |
| warm `verifyThreshold` / inclusion all-in | **16.40×** |
| cold `verifyThreshold` / inclusion contract execution | **43.81×** |
| cold `verifyThreshold` / whole-tensor ingest | 0.45× |
| inclusion all-in / whole-tensor ingest | 0.022× (~45× cheaper) |

So the ZK verification is **not** cheaper than inclusion, and the whole-tensor ingest is far more expensive than both. The paper's “succinctness” result is about the tensor, not about inclusion.

### 2.2 End-to-end admission scenario

`manager.admit` cold costs **395,255 gas**; subtracting the 306,253 verification leaves **89,002 gas** of manager overhead. If an inclusion proof were substituted for the proof check while the rest of the manager path were unchanged, the first-order cost would be **89,002 + 15,072 = 104,074 gas**, a **3.80×** ratio (`395,255 / 104,074`). That is a **scenario**, not an implemented measurement:

- M4d proves membership in a **Poseidon** root keyed by `(validator, r)`; `verifyEntry` uses the data layer's **keccak** root keyed by validator address. Replacing one with the other requires resolving the root/position map (D-7) and adding the admission checks that the circuit currently performs (domain and threshold).
- The manager overhead need not be identical in an inclusion path; the scenario holds it constant only to isolate the verification term.
- Real transaction calldata and L1 gas prices are excluded from both sides.

### 2.3 Aggregation / recursion break-even

The recursive-SNARK cost of ~250k gas is an **estimate**, not a measurement, and is not used by the delivered design. Under the hypothetical that one aggregated proof covers `K` validators for `C_agg = 250,000` gas and replaces one inclusion per validator:

```text
C_agg / K < 15,072  →  K >= 17
```

For `K <= 16`, even the unmeasured recursive estimate does not beat per-entry inclusion on gas. Above `K = 17`, the gas case becomes plausible, but proving time, recursion correctness, verifier/key changes, and the cost of building the aggregate are unmeasured. This is a **target to test**, not a result. The same calculation for several `C_agg` values is in the output file.

## 2.4 Batch verification prototype (T2c)

A batch verifier for K M4d proofs in one call was built and measured in [`experiments/batch-verify/`](experiments/batch-verify/) (isolated Foundry project; not production). With `viaIR`, single `verify` is 340,262 gas; batch per-proof gas falls from 383,935 (K=1) to 145,621 (K=17) and 136,141 (K=64) — a 2.5× improvement over individual verification, but **still ~9× the 15,072 all-in inclusion** at K=64 and linear in K. The T2 recursive break-even (K ≥ 17 at 250k) was for a hypothetical one-proof recursion; the batch at K=17 measures 2,475,558 gas and does not validate it. Batch verification is therefore not a gas argument for ZK; only true recursion (one constant-size proof) or a privacy property could change the decision. See [batch-verification.md](batch-verification.md) and [recursion-feasibility.md](recursion-feasibility.md).

## 2.5 Privacy prototype (T2e)

A norm-private threshold variant of M4d hides `norm` as a witness and publishes `[root, epoch, validator]`: **5,661 constraints** vs 4,827 (+834, +17.3%), statement 3 words, binding 3/3, setup/prove times similar in one run, threshold boundary (`norm < Theta_r` rejected, `>= Theta_r` accepted). But the current payment rule `S_f(T) = max(S_min, Theta - C_R(T))` needs `norm`; hiding it removes the manager's ability to compute the reputation discount. Fixed stake, coarse buckets, committing the fee (which inverts to the norm), or a private payment proof are all protocol changes. No Solidity verifier/gas is measured for the private statement. See [privacy-circuit.md](privacy-circuit.md).

## 3. What the current ZK spend does buy

- A **validator-bound** proof that a leaf `Poseidon(i, T(i))` is in the epoch's Poseidon root, plus the one-sided `T(i) < 1` domain check, checked in the admission path.
- A constant-size **256 B** proof and no need to transmit the whole tensor to the destination chain (the 684,064-gas comparison).
- It does **not** establish the Cost of Attack, and it does **not** make the tensor private: the tensor is public/re-derivable from consensus events, and the current statement publishes `T(i)`.

Whether the proof is worth its cost is therefore an empirical question about the **incremental property** it buys. Candidate properties:

1. **Aggregation/recursion:** one proof for many validators or epochs; unmeasured; estimate-only break-even at K ≥ 17.
2. **Privacy with hidden inputs:** only if the statement is changed so the witness is not public; the current tensor is public, so this is a future design question, not a current benefit.
3. **Root unification / cross-chain composition:** a single commitment usable by admission and fraud proofs; open (D-7), and not unique to ZK.

## 4. Decision rule (proposed for W3/T2)

1. **Do not claim** that ZK is economically required for per-entry admission; the current evidence says the opposite for that path. **Option A (inclusion admission) is selected for prototyping**; the probe measures `verifyEntry` at 15,061 gas and inclusion admission at 86,693 cold (T2 scenario 104,074 vs 395,255 for M4d; see [option-a-decision.md](option-a-decision.md)). Adoption still requires D-7/root unification, manager checks and audit; the delivered path remains M4d.
2. **Batch verification was measured (T2c):** it is linear and remains ~9× inclusion at K=64; it does not earn the premium. **Measure** a true recursive one-proof prototype or a concrete privacy use case before adopting ZK for cost reasons. Adopt it only if its end-to-end gas plus proving cost beats inclusion at the intended batch size, or if it provides a property inclusion cannot.
3. If no such case is demonstrated, **evaluate a keccak-inclusion admission path**: it requires root unification (D-7), an explicit manager check of the admitted norm, a new R1CS/statement decision, and an external audit. It is not a drop-in.
4. Keep both paths in the roadmap: M4d remains the delivered admission circuit; inclusion remains the cheaper per-entry check and the fraud-proof primitive. The decision belongs to W3/W4, not to an announcement.

## 5. Limits of this experiment

- It is an arithmetic model over committed gas measurements, not a new on-chain run; the script validates provenance but does not re-execute Foundry.
- The 15,072 all-in inclusion figure comes from a deleted temporary probe; the committed p12 memo decomposes it and retracts earlier numbers. Re-measuring it is a legitimate follow-up.
- The 250k recursion figure is an estimate; there is no recursive prover, verifier, or proving-time measurement in this repository.
- The end-to-end inclusion scenario assumes the manager overhead is unchanged and does not price root unification (D-7) or a new admission check.
- No fiat/AVAX price is assumed; gas is the unit. A deployment decision needs the L1's gas price and the value of the property bought.

## 6. Reproduction

```bash
python3 docs/research/experiments/zk_vs_inclusion.py --check
python3 docs/research/experiments/zk_vs_inclusion.py --write   # regenerate output
```

The script fails closed if an evidence value is missing or the paper and p12 memo disagree.
