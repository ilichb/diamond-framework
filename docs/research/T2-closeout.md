# T2 — closeout: the ZK-vs-inclusion question for per-entry admission

**Status:** **closed for per-entry admission** (2026-12-22). This closes the T2 decision memo; it does **not** change the paper, contracts, tag, DOI or anchor. M4d remains the delivered admission path; Option A (inclusion) remains selected for prototyping, not adopted.
**Related:** [T2 cost model](zk-economics.md) · [Option A decision](option-a-decision.md) · [T2g full flow](option-a-full.md) · [T2c batch](batch-verification.md) · [T2d recursion](recursion-feasibility.md) · [T2e privacy](privacy-circuit.md) · [P-12 diff](p12-merkle-diff.md) · [P-21 age](p21-age-rule.md) · [D-7 spec](../architecture/d7-root-leaf-spec.md)

## Decision

1. **Per-entry admission does not justify ZK on current evidence.** Inclusion is cheaper:
   - verification-level: 20.32× cold (306,253 vs 15,072 gas);
   - first-order end-to-end scenario: 3.80× (395,255 vs 104,074);
   - full manager + real vault (T2g v2): **2.84× cold / 2.61× warm** (139,049 / 126,540 vs 395,255 / 329,682);
   - batch verification (T2c): linear, ~9× inclusion at K=64 (136,141 gas/proof); not a proof aggregation;
   - recursion (T2d): no recursive prover/verifier; the 250k estimate and K ≥ 17 are unvalidated;
   - privacy (T2e): hiding `norm` costs +834 constraints (+17.3%) and breaks `S_f(T)`; no payment redesign.
2. **Option A is the selected prototype, not an adopted protocol.** M4d and the v0.3.1 contracts remain delivered; adoption requires the D-7 spec/migration, manager/registry path, access control, tests and external audit.
3. **P-12 count binding does not need ZK.** The Merkle diff verifier + registries derive `changedEntries` from a proof (paths and compact frontier); frontier transition 1/3/10/50 changes = 208k/242k/390k/1.44M gas (prototype, `viaIR`, calldata excluded). Unlisted changes, 51 changes, wrong old root and non-sequencer are rejected. Production integration, compaction/real-tx measurement and audit are open.
4. **P-21 is not closed.** The age prototype makes an unchanged leaf ineligible after `A` epochs, and a manager/vault admission gate applies it (142,874 gas, 3/3 tests); only a real leaf change refreshes. A validator can change to another false value, an already admitted validator is not ejected, and the `A`/renewal/exit policy is open. P-21 remains a separate rule from P-12.
5. **Recursion/privacy are deferred for admission.** Revisit only if a concrete property (privacy, aggregation) is required by a buyer/use case; the Keccak-in-circuit and ceremony/audit costs then return.
6. **Epoch-transition ZK is not needed for count binding.** If a private transition is required, the hash/statement decision reopens; a Merkle diff over the single Keccak tree is the current prototype.

## Evidence

- T2 cost model: [zk-economics.md](zk-economics.md), [experiment](experiments/zk_vs_inclusion.py).
- T2c batch: [batch-verification.md](batch-verification.md) — K+3 pairings, K×256 B proof material; linear.
- T2d recursion: [recursion-feasibility.md](recursion-feasibility.md) — Grumpkin cycle real; verifier gadget/ceremony absent.
- T2e privacy: [privacy-circuit.md](privacy-circuit.md) — +834 constraints; fee conflict.
- T2f/T2g: [option-a-decision.md](option-a-decision.md), [option-a-full.md](option-a-full.md) — `verifyEntry` 15,061; admission 139,049 cold; 16/16 tests.
- P-12: [p12-merkle-diff.md](p12-merkle-diff.md) — 23 P-12 tests + 4 P-21 tests in the project.
- P-21: [p21-age-rule.md](p21-age-rule.md), [`experiments/p21-manager/`](experiments/p21-manager/) — age and manager/vault gate.
- D-7: [d7-root-leaf-spec.md](../architecture/d7-root-leaf-spec.md) — proposed leaf/tree/epoch digest; not adopted.

## Open (not part of this closeout)

- ACP-99 integration (the repo does **not** implement ACP-99; paper says so); buyer discovery precedes any build.
- D-7 migration (ingestion sorted/unique, 512 zero-padding vs 500 odd promotion, vectors, fraud path, M4d retirement).
- P-12 production integration, compact proof measured with calldata, audit.
- P-21 policy for admitted validators (renewal/ejection/slash), challenge/unbonding, liveness; audit.
- Identity/Sybil, attribution, collusion sanctions, empirical calibration; external audit.

## Non-claims

- This closeout is a **project decision**, not a protocol/paper claim; no contract, tag, DOI or anchor changed.
- It does not claim Option A is adopted, audited or production-ready.
- It does not claim ZK is useless: it is not justified for per-entry admission on current evidence; privacy/recursion remain possible future properties.
- It does not claim P-12/P-21 closed.
