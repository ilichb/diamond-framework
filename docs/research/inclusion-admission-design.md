# T2b — What an inclusion-based admission path would require

**Status:** design sketch + isolated inclusion-admission probe measured 2026-12-22 (T2f); **Option A selected for prototyping**; no production contract change; no claim in the paper.
**Last reviewed:** 2026-12-22
**Related:** [T2 cost model](zk-economics.md) · [T2 experiment](experiments/zk_vs_inclusion.py) · [research agenda](README.md#t2--the-zk-value-case-versus-inclusion-proofs) · [p12 memo](../architecture/p12-freshness-binding.md)

T2 measured the cost gap; this note asks what it would take to act on it. It does not adopt the path and does not change the delivered contracts.

## 1. Why it is not a drop-in

Three facts prevent simply swapping `verifyThreshold` for `verifyEntry`:

1. **Two roots.** M4d admission proves membership in a **Poseidon** root keyed by `(validator, r)` (`statementRoot`). `AVIPRegistry.verifyEntry` checks membership in the data layer's **keccak** root keyed by validator address (`root`). They are separate per-epoch slots (P-16), and the position-to-validator map is open item **D-7**.
2. **Two statements.** M4d proves the leaf `Poseidon(i, T(i))` is in the epoch root, publishes `T(i)`, and enforces the one-sided `T(i) < 1` domain. An inclusion proof only proves that a leaf is in a root; the domain and threshold checks would move to the manager (or another circuit).
3. **Two histories.** The manager's `admit` currently consumes `certifiedNorm` and a Groth16 proof; changing that ABI changes the admission path, the tests, the audit surface and the deployment. It is a protocol change, not a benchmark substitution.

## 2. Option A — unify on one keccak tree and admit by inclusion

A concrete minimal design to evaluate:

- **One epoch root** for admission and fraud: a keccak Merkle tree keyed by validator address over `T(i)` leaves; `AVIPRegistry.verifyEntry` already checks it at depth 9 (≤6,990 gas execution; 15,072 all-in in a batch). The Poseidon tree and M4d proof would move to a separate legacy/audit path or be retired.
- **Admission:** the validator submits `(i, T(i), keccak proof)`; the manager/registry checks:
  1. the proof against the epoch's keccak root (`verifyEntry`);
  2. `T(i) < 1` (the domain guard) and `T(i) >= Theta_r` (the threshold);
  3. the leaf's address is the caller (no replay for another validator);
  4. the epoch is the current/latest admissible epoch and not retired.
- **No circuit, no trusted setup, no ceremony key, no Groth16 verifier** on this path. This removes the R1CS-freeze and ceremony blockers for admission, and removes the 306,253-gas verification term. It also removes the "proof of a statement" property: the on-chain check is a data availability/inclusion check plus a threshold comparison, not a proof that an off-chain formula was executed.
- **What is lost / must be replaced:** the M4d proof's binding of the leaf to a Poseidon root; any privacy (the tensor is public today, so none is lost unless a future statement hides inputs); the ZK-specific composition (recursion, cross-chain proof reuse). The security story relies on the data layer/fraud proofs, the root commitment and the manager checks — which is already the trust model for `T(i)` (the circuit never saw the events; the sequencer writes the entries; §10.2).
- **What must be resolved first:**
  - **D-7**: the map between the tensor entries and the address-keyed tree; if there is one keccak tree keyed by address, the bridge is no longer needed for admission, but the data-layer ingestion and the fraud proof must key the same leaves.
  - **Epoch/root management:** which root is current; how a validator proves against a past/current epoch; how an epoch is retired; relation to P-12/P-21.
  - **Domain/threshold checks:** Solidity comparisons on `T(i)` must enforce `0 <= T(i) < 1` and `T(i) >= Theta_r`; the current circuit's one-sided check and the registry's `>= 2^64` guard are replaced by explicit range checks, tested at boundaries.
  - **Replay / double admission:** root + address + epoch; a validator with multiple leaves or an old root; current M4d grows a validator-bound statement, inclusion must match it.
  - **Fraud/attribution:** admission by inclusion does not attribute a fraudulent leaf to a validator either; the T3 work is still required.
  - **Audit/evidence:** a new admission path changes contracts (not in the current anchor) and needs an external audit; all existing 41-script evidence and the M4d-only statements would need to be re-scoped; the paper's circuit section would need a successor statement.
- **Cost estimate first order:** 15,072 all-in inclusion + manager overhead (89,002 from the current path, held constant as a scenario) = **104,074 gas**, versus 395,255 cold for M4d admission; the manager would also need the threshold/domain checks, which may add a few thousand gas (unmeasured). This is still ~3.8× cheaper in the scenario of T2, before counting the removal of proving and ceremony costs.

## 3. Option B — keep M4d and earn the ZK premium

- **Aggregation/recursion:** one proof for K validators; T2's estimate-only break-even is K ≥ 17 at C_agg = 250k (unmeasured). Need a recursive prover/verifier, proving time, key/verifier changes and an audit; not in the current tree.
- **Privacy:** only if a future statement hides inputs; the current tensor is public. This is a future design question, not a current benefit.
- **Other statement:** e.g., a proof over a history or cross-chain state that inclusion cannot express. Needs a concrete security property and a cost comparison.
- **Decision:** adopt only if a measured prototype beats inclusion at the intended batch size or provides a property inclusion cannot. Otherwise Option A is the cheaper per-entry admission.

## 4. Evaluation plan (before choosing)

1. **Prototype (test-only, outside production):** implement an admission function in a scratch/test contract that checks a keccak inclusion proof + `0 <= T < 1` + `T >= Theta_r` against a checker root; measure gas at depth 9 for 1, 10 and 100 admissions; test replay, wrong leaf, wrong root, boundary `T` values.
2. **Root unification study:** document the leaf schema for both the current data-layer keccak root and the M4d Poseidon root; resolve D-7 on paper; identify whether one tree can serve admission and fraud proofs without changing the ingestion formula.
3. **Security/trust comparison:** write the trust model for Option A vs current M4d: who writes leaves, who can forge, what the root commits to, what fraud proofs cover, what the manager checks, and what an attacker can do with a wrong leaf. Compare with §10.2's existing assumptions.
4. **Audit/evidence impact:** list contracts, tests, scripts, paper claims and F-log entries that would change; estimate the re-anchor and audit work; do not edit the production path until the design and audit scope are agreed.
5. **Decision memo:** choose Option A, Option B or keep both; state the property bought, the gas/proving trade-off, and the residual trust assumptions.

## 5. Prototype measurement (2026-12-22, T2f)

The isolated probe in [`experiments/inclusion-admission/`](experiments/inclusion-admission/) calls the real `AVIPRegistry.verifyEntry`, checks the domain/threshold and the manager's stake math, and measures:

- `verifyEntry` depth 9: **15,061 gas** (matches p12's 15,072 all-in; proof in memory; a storage-backed test proof would add ~20k harness SLOADs);
- inclusion-admission probe, cold: **86,693 gas** (simplified vs the full manager: no custody/surcharge/token transfer);
- T2 full-manager inclusion-equivalent scenario: 104,074 gas; M4d cold admission: 395,255 gas; ~3.8× relative.

Nine tests pass (valid, boundary `Theta_r`, below threshold, `WAD`, tampered proof, unknown epoch, replay, underfunding, gas). Details and limits: [option-a-decision.md](option-a-decision.md). The probe validates the cost and guards; it does not implement D-7/root unification, the full manager path, or an audit.

**T2g full-flow extension:** [option-a-full.md](option-a-full.md) implements one Keccak tree root for admission/fraud, a fork of the manager with inclusion, the real `AVIPStakeVault`, surcharge/re-admission and invariants. **Leaf correction:** the T2g draft put `epoch` in the leaf; that breaks `changedEntries <= 50` (all leaves change per epoch). The corrected prototype uses the data-layer stable leaf `keccak256(abi.encodePacked(address, norm))` and the epoch digest `keccak256(abi.encodePacked(epoch, treeRoot))`. Measured **139,049 cold / 126,540 warm** admission gas (M4d 395,255 / 329,682); 11 unit + 5 invariant tests pass. P-12 binding is prototyped separately with a Merkle diff proof ([p12-merkle-diff.md](p12-merkle-diff.md)); it is still isolated and unaudited.

## 6. Non-claims

- This is not an adopted design; the delivered admission path remains M4d with a development key.
- Inclusion admission would not by itself solve attribution, P-12/P-21, collusion sanctions, identity/Sybil or the Cost of Attack.
- The 3.8× end-to-end scenario holds manager overhead constant and excludes root-unification and new range-check costs; it is a lower-bound shape, not a measured end-to-end result.
- The security of an inclusion path rests on the data layer and the root/ingestion assumptions; it is not "trustless" merely because it removes the ZK proof.
