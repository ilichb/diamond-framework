# Option A decision — verify, correct, and prototype inclusion admission

**Status:** **Option A selected for prototyping** (not adopted for production; the delivered path remains M4d). T2 closeout proposal (DEC-13 pending owner confirmation): [T2-closeout.md](T2-closeout.md). The isolated probe is in [`experiments/inclusion-admission/`](experiments/inclusion-admission/); no production contract, tag, DOI or anchor changed.
**Last reviewed:** 2026-12-22
**Related:** [T2 cost model](zk-economics.md) · [T2b design](inclusion-admission-design.md) · [T2c batch](batch-verification.md) · [T2d recursion](recursion-feasibility.md) · [T2e privacy](privacy-circuit.md) · [W1 P-12](../architecture/p12-freshness-binding.md) · [roadmap](../roadmap.md)

## 1. Verification of the strategic reading

The sprint-B reading is mostly correct; two claims need narrowing before they become decisions.

| Claim in the reading | Verdict | Correction / evidence |
|---|---|---|
| OTS confirmation seals v0.3.1 custody; “inmutable y auditable de extremo a extremo” | **Mostly verified, one overclaim** | `ots info` shows 3 Bitcoin block attestations (981106, 981112, 981114); block headers verified via Blockstream; 41/41 outputs reproduced. The **artifact and anchor** are fixed and reproducible; there is **no external security audit**, and `main` continues to move. “End-to-end auditable” should mean reproducible custody, not audited security. |
| T2c batch remains linear and ~9× inclusion | **Verified** | K=64: 8,713,001 total, 136,141/proof, 2.50× better than individual, 9.03× the 15,072 inclusion; K+3 pairings and K×256 B proof material. `viaIR` caveat: single verify 340,262 vs production 306,253. |
| T2d: Grumpkin scalar field is BN254 `F_p`; cycle is real; blocker is gadget/ceremony | **Verified, refined** | Grumpkin is over `F_r` with scalar `F_p`; a Grumpkin outer circuit can express the BN254 verifier natively. The blocker is the **pairing/verifier gadget** (absent from `ark-groth16` and the lockfile), plus key/ceremony/audit — engineering/security cost, not an impossibility. The 250k/K≥17 estimate remains unvalidated; batch K=17 is 2,475,558 gas. |
| T2e privacy: +17.3% constraints; breaks the fee rule | **Verified** | 5,661 vs 4,827 constraints (+834); 3-word public statement; binding 3/3; threshold boundary; no Solidity verifier measured. `S_f(T)` needs `norm`; hiding it requires fixed stake, buckets/range, fee commitment (inverts) or private payment. |
| A1: inclusion “resuelve de raíz la barrera de entrada” | **Not verified as stated** | The probe measures `verifyEntry` at 15,061 gas and a cold inclusion-admission probe at 86,693 gas; the full-manager scenario is 104,074 vs 395,255 for M4d (~3.8×). That is a large **relative** saving, but the absolute saving (~291k gas) is small at typical L1 gas prices relative to the capital floor/stake, which is the dominant entry barrier. Option A also adds root unification (D-7), manager range/threshold checks, a new admission path and audit; it removes the admission ceremony, not all trust assumptions. |
| A2: Option A gives a real baseline for recursion decisions | **Verified and done** | The probe is the measured baseline: `verifyEntry` 15,061 gas; probe admission 86,693 cold; tests replay/tamper/epoch/boundary/underfunding. **T2g full flow (v2):** 139,049 cold / 126,540 warm, real vault, surcharge, invariants; stable leaf + epoch digest; see [option-a-full.md](option-a-full.md). |
| A3: with cheap inclusion admission, reserve ZK for one epoch transition proof (Δ ≤ γN) | **Hypothesis refined; binding does not need ZK** | The T3 Merkle diff prototype binds `changedEntries` to the actual delta on the Keccak tree without a circuit/ceremony (P-12); P-21 age is still separate. If a *private* transition is required, a ZK circuit and its hash/ceremony decision return. |

## 2. Measured Option A baseline (T2f)

Isolated Foundry project [`experiments/inclusion-admission/`](experiments/inclusion-admission/), using the **real** `AVIPRegistry.verifyEntry` and the manager's stake math; no production changes. Raw output: [`output.txt`](experiments/inclusion-admission/output.txt); table: [`gas_table.csv`](experiments/inclusion-admission/gas_table.csv).

| Metric | Gas | Note |
|---|---:|---|
| `verifyEntry` depth 9 (500 entries + 12 padding) | **15,061** | Matches p12's 15,072 all-in; single call with proof in memory; a storage-backed test proof would add ~20k of harness SLOADs (not protocol gas) |
| Inclusion admission probe, cold | **86,693** | Includes root storage read, domain/threshold checks, stake math, 3 storage writes, event; **simplified** vs full manager (no custody/surcharge/token transfer) |
| T2 full-manager inclusion-equivalent scenario | 104,074 | Manager overhead 89,002 held constant + inclusion 15,072; not separately measured in this probe |
| M4d manager admission, cold | 395,255 | Delivered path, measured (T2 evidence) |
| Relative | **3.80×** (scenario) / **4.56×** (probe vs M4d) | Relative gas; absolute fiat depends on gas price and is not assumed |

**T2g full-flow update (2026-12-22, v2):** the full manager fork + real `AVIPStakeVault` measures **139,049 gas cold / 126,540 warm** (deposit 191,060; re-admission with surcharge 78,434), versus M4d 395,255 cold / 329,682 warm — **2.84× / 2.61×** cheaper. The earlier 104,074 scenario was a lower bound; see [option-a-full.md](option-a-full.md). 11 unit tests and 5 invariant/deep-sequence tests pass. **Leaf correction:** the epoch must NOT go inside each leaf (it would change all 500 leaves per epoch and break `changedEntries <= 50`); the prototype uses the stable data-layer leaf `keccak256(abi.encodePacked(address, norm))` plus epoch digest `keccak256(abi.encodePacked(epoch, treeRoot))`. **P-12:** the T3 Merkle diff prototype ([p12-merkle-diff.md](p12-merkle-diff.md)) binds the changed count to the actual delta without ZK/Keccak-in-circuit; a future privacy/ZK transition would reopen the hash/ceremony question. Still not production/adopted.

Nine tests pass: valid inclusion; exact `Theta_r = 0.5 WAD` accepted; below-threshold rejected; `norm = WAD` rejected; tampered proof rejected; unknown epoch rejected; replay rejected; underfunded rejected; gas measurement. The probe does **not** implement the full manager (custody, ejection surcharge, token transfers), root-unification (D-7), or an audited admission path. It validates the core cost and the guards, not a production design.

## 3. Decision

**Option A is selected for prototyping, not for adoption.**

- **Why:** it is the cheapest per-entry path by a wide margin (15,061 gas for `verifyEntry`; ~3.8× cheaper end-to-end in the T2 scenario), it provides the measured baseline against which recursive or privacy work must be justified, and it is the most direct way to reduce admission complexity for a future release.
- **What it does not mean:** the delivered v0.3.1 path remains M4d; no production contract changes; no new tag/DOI/anchor; adoption still requires D-7 root unification, a manager/registry inclusion path with range/threshold checks, security review, and an audit.
- **Recursion/privacy:** paused for admission on the current evidence. True recursion needs a Grumpkin verifier gadget and new ceremony/audit; privacy needs a payment redesign. Neither is justified for per-entry admission before an A baseline is adopted or a property inclusion cannot provide is specified.
- **W1/W3 hypothesis to test next (not a claim):** once admission is inclusion-based, evaluate an **epoch-transition** statement (binding `changedEntries`, P-12) as a candidate for the remaining ZK use, with one proof per epoch amortised over the epoch's validators. First answer whether the admission tree (keccak) and transition statement (Poseidon/other) can share a root (D-7) without making the transition circuit impractical; P-21 age is separate and not solved by this proof.

## 4. Next steps (Option A path)

1. **Design/spec:** one root / leaf schema for admission and fraud; D-7; epoch/root lifecycle; manager range/threshold checks; replay and caller binding; the P-12 transition statement as an optional epoch proof.
2. **Production prototype (not this probe):** full manager/registry inclusion path with custody/surcharge; tests for all guards; gas for single and batch admissions; compare with T2's 104,074 scenario.
3. **Security/audit:** threat model for inclusion admission (who writes leaves, root freshness, forged leaves, bridge assumptions, sequencer/guardian roles) and an external audit before any release.
4. **W1 synergy:** the P-12 binding prototype uses a Merkle diff proof (no ZK); integrate/compact it and decide whether count binding is enough; P-21 remains separate. Only a privacy requirement would bring back a ZK circuit.

## 5. Non-claims

- Option A does not solve attribution, P-21 age, collusion sanctions, identity/Sybil, or Cost of Attack; T1/T3 remain.
- The probe is not audited, not a full manager, and not deployed.
- The 3.8× is a gas ratio; it does not establish that admission gas is the binding barrier to entry; the capital floor likely dominates at typical gas prices.
- The epoch-transition ZK hypothesis is unmeasured; no proof or circuit exists.
- The “inmutable/auditable” wording applies to the anchored artifact + OTS custody, not to an external security audit of the contracts.
