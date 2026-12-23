# P-21 — Age rule for unchanged leaves (prototype)

**Status:** isolated research prototype; **not** production, not audited; P-21 is **not** closed. This is the age/eligibility rule; P-12 (count binding) is separate and already prototyped.
**Last reviewed:** 2026-12-22
**Code:** age rule [`experiments/p12-merkle-diff/src/AgeAwareFrontierRegistry.sol`](experiments/p12-merkle-diff/src/AgeAwareFrontierRegistry.sol), [`test/P21Age.t.sol`](experiments/p12-merkle-diff/test/P21Age.t.sol); manager/vault gate [`experiments/p21-manager/`](experiments/p21-manager/); outputs [`p21_output.txt`](experiments/p12-merkle-diff/p21_output.txt), [`p21-manager/output.txt`](experiments/p21-manager/output.txt); tables [`gas_table.csv`](experiments/p12-merkle-diff/gas_table.csv), [`p21-manager/gas_table.csv`](experiments/p21-manager/gas_table.csv).
**Related:** [punishment loop](punishment-loop.md) · [P-12 Merkle diff](p12-merkle-diff.md) · [D-7 spec](../architecture/d7-root-leaf-spec.md)

## 1. What P-21 asks (and what it does not)

P-12 asks whether the **declared count** matches the delta between roots. P-21 asks a different question: an **unchanged fraudulent leaf** never expires; a validator can keep a false entry in the tree indefinitely by simply not changing it. “Adding expiry” to the count rule does not solve this.

The T3 options were: an epoch age bound, re-attestation, and a challenge/unbonding window. This prototype implements the first one on top of the P-12 frontier registry. It is deliberately narrow.

## 2. Rule implemented

`AgeAwareFrontierRegistry` extends the P-12 frontier registry:

- On `postGenesis(root, validators[500])`: the 500 validator addresses are stored in tree-index order; all leaves start with `lastChangedEpoch = 0`. The genesis root is trusted from the sequencer (as in the other prototypes).
- On `transition(FrontierProof)`: after the diff is verified and `changedEntries = indices.length` is derived, the registry sets `lastChangedEpoch[validatorAt[index]] = newEpoch` for each **changed** index. Unchanged leaves keep their old epoch.
- **Age:** `age(v) = latestEpoch - lastChangedEpoch[v]`.
- **Admission eligibility:** `isFresh(v) = known(v) && age(v) <= maxAge`. `maxAge` is an immutable deployment parameter; **there is no paper value**. Tests use `A = 2` as an example; it is not a recommendation.
- **Refresh only by a real leaf change:** a changed leaf must satisfy the diff verifier (old leaf ≠ new leaf). A zero-change transition advances the epoch but refreshes nothing; a leaf cannot be re-attested with the same hash under this rule.

## 3. Measured behaviour

Four tests pass: age expiry; zero-change cannot refresh; unknown validator is not fresh; gas scaling.

| Transition changes | Age registry transition gas | Frontier registry (no age) | Age delta |
|---:|---:|---:|---:|
| 1 | 232,669 | 208,047 | +24,622 |
| 10 | 588,419 | 389,819 | +198,600 |
| 50 | 2,397,939 | 1,437,160 | +960,779 |

- Tested boundary with `A = 2`: after epochs 1 and 2 an untouched leaf is fresh (age 2 at epoch 2); after epoch 3 it is not (`age 3 > 2`). A leaf changed in epoch 3 is fresh.
- Three zero-change transitions advance to epoch 3 and leave `lastChangedEpoch = 0`; the leaf is then not fresh. A zero-change epoch therefore cannot keep an unchanged leaf alive.
- Age updates cost one SSTORE per changed validator; at 50 changes that is material (~0.96M prototype gas). `viaIR`, `optimizer=false`; tx calldata excluded.

## 4. Manager/vault admission gate (prototype)

[`experiments/p21-manager/`](experiments/p21-manager/) forks the T2g manager against the age-aware frontier registry and the real `AVIPStakeVault`:

- `admit` keeps the T2g domain/inclusion/stake/custody logic and adds: `if (!registry.isFresh(validator)) revert StaleLeaf(validator);` **before** building the statement.
- `AgeAwareFrontierRegistry` also exposes `leafFor`/`verifyEntry` (path fold) so admission uses the same tree root/stable leaf/epoch digest as the P-12 frontier transition.
- Three tests pass: fresh admission through the vault; stale leaf rejected after `A=2` zero-change epochs, then accepted after a real leaf change refreshes it; an already admitted validator is **not** ejected by aging (the encoded gap).
- Measured fresh admission with the gate + vault: **142,874 gas** (`viaIR`, `optimizer=false`; compare T2g v2's 139,049 cold measured without `viaIR` — not directly comparable; the gate adds an `isFresh` external call). 

This closes the **admission eligibility** side of P-21 only. It does not add a renewal/ejection rule for admitted validators, and it does not make the age rule a sanction.

## 5. What this solves — and what it does not

**Solves (within the prototype):**
- An **unchanged** leaf is admission-ineligible after `A` epochs; keeping it admitted requires a new leaf.
- A **zero-change** epoch cannot refresh it; only a verified change does.
- The age update uses the P-12 diff's changed indices and a `validatorAt` map; no new proof system, no ZK, no ceremony.
- It is compatible with stable leaves, one root per epoch, epoch digest and P-12 count binding.

**Does not solve:**
- **Changing to another false value refreshes.** A fraudulent validator can submit a different false norm every `A` epochs; age is not honesty. Attribution, fraud proofs, challenges and slashing remain T3/W1.
- **An already admitted validator is not ejected.** This prototype is admission eligibility only. The production manager has no renewal/ejection rule; adding one interacts with slashing, exit and unbonding. P-21 for already-admitted validators is open.
- **Liveness burden:** legitimate inactive validators must change their norm within `A` epochs or lose admission eligibility. That may be unacceptable; a renewal mechanism, fee or grace policy needs a decision.
- **Same-leaf re-attestation** (refreshing without changing the leaf) is not allowed because it would make expiry bypassable. If the product wants re-attestation of an unchanged leaf, it needs a bond/challenge or an independent attestation with its own trust assumptions; not implemented here.
- **No privacy:** changed leaves are revealed; the tensor is public.
- **`maxAge` is a design parameter** with no paper value; no recommendation is made.
- **No challenge/exit/unbonding window**, no role for guardians beyond the registry, no audit, no production integration.

## 6. Relationship to P-12 and T3

- P-12: “did the count match the delta?” — answered by the diff proof; transition also exposes which indices changed, which is what the age rule consumes.
- P-21: “does an unchanged false leaf keep its eligibility forever?” — the age rule removes automatic persistence, but a validator can replace one false value with another and already-admitted state needs a separate rule.
- T3: attribution, validator-controlled leaves, alert→sanction and exit ordering remain open; this prototype does not close the punishment loop.

## 7. Recommendation / next steps

1. **Decide the policy:** whether `A` epochs is acceptable, how legitimate inactive validators renew, and whether an admitted validator must renew or is ejected when the leaf ages out.
2. **Decide the refresh route:** change-only (this prototype), bonded/challenged re-attestation, or a hybrid; each has a bypass/trust trade-off. Do not allow free same-leaf refresh if P-21 is to mean anything.
3. **Integrate with the manager:** the admission gate is prototyped (`p21-manager`); renewal/ejection for admitted validators, interaction with `stakeOf`/`requiredStake`, `slash`, exit/unbonding are still open.
4. **P-21 is still open** until the policy, manager integration, adversarial tests (change-to-other-fraud, inactive legitimate validator, renewal, exit) and audit exist.

## 8. Reproduction

```bash
cd docs/research/experiments/p12-merkle-diff
forge test --match-contract P21AgeTest -vv
cd ../p21-manager
forge test -vv
```
