# Diamond Framework — Roadmap (living)

**Last reviewed:** 2026-12-22
**Current release:** v0.3.1 (artifact 2026-12-20; tag/deposit 2026-12-21; Zenodo publication date 2026-12-20)
**Current TRL:** TRL 3–4 ([assessment](trl/README.md); [JSON](trl/trl-status.json))
**Status:** research prototype, testnet-only; no external security audit; no mainnet.

Research agenda and the three adoption tensions (identity/Sybil, ZK vs inclusion, punishment loop): [research/README.md](research/README.md). This is the current roadmap. The [implementation plan](architecture/implementation-plan.md) is the historical record of how M1–M9 were built; the [paper §10](paper/main.tex) is the normative list of limits and open questions. Where this file and the paper differ, the paper governs.

## 1. Snapshot at v0.3.1

| Item | State |
|---|---|
| Paper / source | 50 pages; `docs/paper/main.tex`; Zenodo DOI [10.5281/zenodo.25464249](https://doi.org/10.5281/zenodo.25464249) |
| Evidence suite | 41 scripts; 41/41 outputs; 27 F-log entries; 1,591 registered claims |
| Gate / anchor | 17/17 (`dgate check`); anchor root `a1d9a9a3…` (11 pairs); OTS **confirmed in Bitcoin** (blocks 981106, 981112, 981114; 3 `BitcoinBlockHeaderAttestation` + 4 pending branches) |
| CI | audit gate, Foundry, Rust, static scanners and 41-output reproduction green on the v0.3.1 code/tag |
| Deployment | Fuji testnet only: development key, mock token, one validator, epoch 0, admission and a test-key 2-of-3 Safe slash; Teleporter/AWM offline only |
| Open core questions | Cost of Attack open (§7, §10); P-12 (delta binding) and P-21 (age of unchanged leaf) open; D-7 (tensor→graph map) open |
| Audit status | Paper/repository consistency audit done and corrected (7 P0, 27 P1; P0 re-audited 7/7); **external security audit not started** |

## 2. What closed in v0.3.1

- **Paper/repository consistency:** all P0 and P1 findings from the 2026-12-20 line-by-line audit corrected and re-audited; F-023–F-027 added; F-012/F-018/F-022 updated.
- **Evidence:** 41 deterministic scripts (new: `admissible_fee.py`, `freshness_budget.py`, `compare_reputation_models_reference.py`), 1,591 registered claims, anchored outputs and OTS.
- **Publication:** PDF + source on Zenodo, GitHub Release and tag `v0.3.1`; README/CITATION/badge aligned with the deposited DOI.
- **Tracking:** [TRL register](trl/README.md) added to `main`, with JSON source, generated table and CI drift check.
- **Not closed:** protocol contracts are unchanged; no new protocol feature, no external audit, no mainnet.

## 3. Workstreams

The order below is a dependency order, not a dated plan. No dates are promised; a release happens when a workstream closes and the evidence, F-log, paper and anchor are updated together.

### W1 — Data-layer binding, age and attribution (paper §7, §10; P-12, P-21)

- **Current:** `changedEntries` is declared by the sequencer and only compared with `γN = 50`; the registry cannot verify the tensor delta (P-12). An unchanged fraudulent leaf does not expire (P-21). v1 does not attribute a fraudulent leaf to a validator; the publisher in the model is the sequencer. Design options and adversarial test plan: [research/punishment-loop.md](research/punishment-loop.md).
- **Next:** bind the declared count to the committed roots; add an age/re-attestation rule; attribute the leaf to its validator; wire fraud reports and collusion alerts to effective sanctions.
- **Exit:** on-chain delta binding and validator attribution, tests and failure cases, paper/F-log update, and a fresh audit/re-anchor.
- **Evidence:** `docs/architecture/p12-freshness-binding.md`, `src/datalayer/`, `verification/mechanism/freshness_budget.py`, `docs/paper/main.tex` §7.2/§7.6/§10.2.

### W2 — Realistic multi-validator Avalanche L1 (TRL 5 gate)

- **Current:** two Fuji deployments; the 2026-12-16 run used one validator, a development key, mock token and a test-key Safe. Teleporter/AWM is an offline wire format and contract set, not deployed; cross-subnet latency is unmeasured. The identity/Sybil threat model is drafted in [research/identity-sybil.md](research/identity-sybil.md); the semi-permissioned/institutional profile is a hypothesis.
- **Next:** deploy to a real Avalanche L1 with multiple independent validators, production keys/roles and real stake/token; activate Teleporter/AWM; measure cross-subnet latency. **Identity/Sybil:** the protocol assumes an identity layer rather than providing one; evaluate a semi-permissioned/institutional L1 as the first deployment profile and write the key-sale/identity threat model ([research T1](research/README.md#t1--identity-and-sybil-resistance-the-first-market)).
- **Exit:** at least two independent validators admitted, live transport, measured latency, no development key, no test-only Safe; remove centralized roles.
- **Evidence:** `docs/audit/fuji-20261216.md`, `docs/architecture/avalanche-integration.md`, `docs/architecture/implementation-plan.md` §5.11/§5.12.

### v0.3.2 review items

See [`docs/audit/evidence/2026-12-23-v0.3.2-open-items.md`](audit/evidence/2026-12-23-v0.3.2-open-items.md): internal-review wording, RMT degree explanation, 233,104 provenance, F-024/25/26 citations, tag record, Zenodo relations, sealed cosmetic, economic adoption finding and T2 DEC-13. No v0.3.2 release is committed; v0.3.1 remains immutable.

## W3 — Production cryptography and external security audit

- **Current:** M4d (4,827 constraints) is a per-validator leaf circuit and the installed verifier is a development key; the R1CS is a candidate; V3 (94,438) is the earlier global-norm design; recursion is a deferred benchmark. Foundry: 355/0/0 with RPC, 354/0/1 offline; deep fuzz 24/24 at 512×256 (not a proof); Halmos is a bounded one-actor PASS; the seven Lean theorems are external algebraic models, not a protocol formalization. **T2 closeout proposal (DEC-13 pending owner confirmation)** ([closeout](research/T2-closeout.md)); M4d remains delivered. **T2 model (2026-12-22):** cold `verifyThreshold` 306,253 gas vs 15,072 all-in inclusion (**20.32×**); end-to-end admission scenario 395,255 vs 104,074 (**3.80×**); recursion break-even **K ≥ 17** under the unmeasured ~250k estimate. **T2c batch prototype:** K M4d proofs in one call is linear; 136,141 gas/proof at K=64 (2.5× better than individual) but still **~9× inclusion**; recursion remains untested. **T2e privacy prototype:** norm hidden as witness; +834 constraints (+17.3%); breaks the current fee `S_f(T)` without a payment redesign; no on-chain verifier measured. **T2f Option A probe:** `verifyEntry` 15,061 gas; inclusion admission probe 86,693 cold. **T2g full flow (v2):** one Keccak tree root + stable data-layer leaf + epoch digest, manager fork + real vault + surcharge/re-admission; **139,049 cold / 126,540 warm** vs M4d 395,255 / 329,682; 11 unit + 5 invariant tests; **A selected for prototyping**; D-7/root spec, data-layer/fraud migration, access control and audit remain open. **P-12 prototype:** Merkle diff verifier (paths + compact frontier) and registries derive `changedEntries`; frontier transition 1/3/10/50 = 208k/242k/390k/1.44M gas; unlisted/51/old-root/non-sequencer rejected; not production/audited; [D-7 spec](architecture/d7-root-leaf-spec.md) drafted. **P-21 prototype:** age rule via `lastChangedEpoch`; unchanged leaf ineligible after `A`; only a real change refreshes; age transition 1/10/50 = 233k/588k/2.40M gas; manager/vault admission gate prototyped (142,874 gas; 3/3 tests); changing to another false value refreshes and admitted not ejected; P-21 open. See [research/zk-economics.md](research/zk-economics.md), [research/batch-verification.md](research/batch-verification.md), [research/privacy-circuit.md](research/privacy-circuit.md), [research/option-a-decision.md](research/option-a-decision.md).
- **Next:** Groth16 trusted setup/ceremony, freeze the R1CS, audit the circuit and contracts externally, replace development keys, and publish the audit reports; scale Halmos from one to five actors; decide whether a protocol-level Lean formalization is in scope. **ZK value case:** per-entry Keccak inclusion costs ≤6,990 gas contract execution / 15,072 all-in in a batch, versus 247,211 warm / 306,253 cold for `verifyThreshold`. **Option A is selected for prototyping** (T2f: `verifyEntry` 15,061 gas, inclusion admission 86,693 cold; T2 scenario 104,074 vs 395,255); adoption requires D-7/root unification, the full manager path and an audit. Recursion/privacy are not adopted; the W1 epoch-transition ZK hypothesis is unmeasured ([research T2](research/README.md#t2--the-zk-value-case-versus-inclusion-proofs), [Option A decision](research/option-a-decision.md)).
- **Exit:** ceremony transcript, frozen R1CS, independent circuit and contract audit reports, no test keys; five-actor symbolic result or an explicit boundary.
- **Evidence:** `docs/paper/main.tex` §4/§9.4; `src/zk/`; `integrations/avalanche/`; `docs/audit/evidence/2026-12-19-halmos-boundary.md`; `ilichb/diamond-lean`.

### W4 — Empirical calibration and mechanism decisions

- **Current:** CIR/jump, activity, tensor rank, collusion graphs and payment demand are calibrated on synthetic/reference settings. The deployed fee is `F0* = 0.05`, an IR-safe lower bound; the admissible optimum is `0.07667`; the contract has not been moved to it. Bootstrap results (22.4% mean stake reduction under `hybrid_no_decay`) and Tucker results are conditional on the reference setup.
- **Next:** calibrate reputation dynamics, activity, payment demand, tensor rank/block structure and collusion on real multi-chain validator data; test out of sample; decide whether to deploy `0.07667` or keep `0.05`.
- **Exit:** out-of-sample calibration and replication on real histories, graphs and tensors; documented fee decision and, if changed, contract tests and a new audit/re-anchor.
- **Evidence:** `docs/paper/main.tex` §2, §3, §5, §6, §8; `verification/stochastics/`, `verification/tensor/`, `verification/rmt/`, `verification/bootstrap/`, `verification/mechanism/`.

### W5 — Evidence operations and next release

- **Current:** v0.3.1 is deposited; OTS is **confirmed in Bitcoin** at blocks 981106, 981112 and 981114 (3 `BitcoinBlockHeaderAttestation`, 4 pending branches remain in the receipt); arXiv submission has not been made.
- **Next:** keep the evidence chain, TRL and roadmap current; archive the confirmed OTS receipt (`.ots` sha256 `bb018540…`); prepare the next release only when W1–W4 produce new claims or code.
- **Release checklist (definition of done):** every new number has a script or is labelled; F-log records corrections; registry is remapped; `dgate check` 17/17 and `dgate numbers` OK; paper/source/PDF rebuilt; anchor re-generated (root, OTS); CI green; Zenodo deposit with the next DOI; TRL/roadmap and README updated.
- **Not a version promise:** v0.3.2/v0.4 numbering is decided at release time; no protocol feature is announced here.

## 4. Critical path to TRL 5

Derived from the [TRL register](trl/README.md#critical-path-to-trl-5):

1. **Real multi-validator L1** (W2): multiple independent validators, live Teleporter/AWM, measured latency, no development key.
2. **Data-layer and execution gaps** (W1): P-12 binding, P-21 age/re-attestation, validator attribution, alert→sanction path.
3. **Production cryptography and audit** (W3): trusted setup/ceremony, frozen R1CS, external circuit and contract audits, no test-only Safe.
4. **Empirical calibration** (W4): out-of-sample CIR/activity/tensor/collusion/payment calibration on real data.

A component reaches TRL 5 only when its relevant environment and evidence exist; the current assessment is TRL 3–4 and no component is at TRL 5.

## 5. Open decisions

| Decision | Current state | Where |
|---|---|---|
| Fee: deploy `0.07667` vs keep `0.05` | Open; `0.05` is the deployed IR-safe lower bound | paper §6; W4 |
| D-7 tensor→collusion-graph map | Open; no derivation in the repo | paper §5; `implementation-plan.md` D-7 |
| R1CS freeze and ceremony | Open; M4d is a candidate, dev key installed | paper §4; W3 |
| External audit scope and timing | Not started; required before any mainnet claim | paper §10; W3 |
| Five-actor Halmos / protocol Lean | Open; one-actor PASS, external algebraic models only | W3 |
| arXiv submission | Not made; Zenodo is the current record | W5 |
| First deployment profile: open vs semi-permissioned/institutional L1 | Open; identity/Sybil layer assumed, not provided | research T1; W2 |
| ZK vs per-entry inclusion proof | **Option A selected for prototyping** (not adopted; M4d remains delivered): T2g full flow **139,049 cold / 126,540 warm** (M4d 395,255 / 329,682); stable leaf + epoch digest; real vault + surcharge + invariants; T2c batch linear ~9× inclusion; recursion/privacy unproven. P-12 can be bound with Merkle diff without ZK (path + compact frontier registries); [D-7 spec](architecture/d7-root-leaf-spec.md) drafted. Adoption requires D-7 freeze, data-layer/fraud migration, manager access control, audit | [Option A decision](research/option-a-decision.md); [T2g](research/option-a-full.md); [P-12 diff](research/p12-merkle-diff.md); W3 |
| Validator attribution and slashing roles | Open; v1 publisher is the sequencer; slashAuthority is a role | W1; research T3 |
| Modelo económico vs PoS puro | Abierto: el paper mide IR vs no participar; `U_Diamond − U_PoS = ω·C_R − F0 ≤ −0.01` sin restricción de capital; el valor solo aparece con barrera dura 60–100 % o PoS no disponible | [T2-closeout](research/T2-closeout.md); v0.3.2 |
| Privacy vs reputation-weighted fee | Open; norm-private circuit +834 constraints, but hides the norm the fee `S_f(T)` needs; payment redesign required | [T2e](research/privacy-circuit.md); W3 |
| `APIV` prefix expansion (D-2) | Open; documentation-only | `implementation-plan.md` D-2 |

## 6. Out of scope / non-goals

- No mainnet deployment, production verifier, ceremony key or external audit is claimed before the relevant gates close.
- No token sale, emissions program or incentive launch is part of this roadmap.
- The recursive SNARK remains a deferred benchmark; the delivered admission path is M4d.
- Cost of Attack is an open question in §7 and §10; this roadmap does not claim it is preserved.
- No dates, funding commitments or partner names are promised here.

## 7. Release history

| Version | Date | State | Record |
|---|---|---|---|
| v0.3.1 | 2026-12-20 (artifact); 2026-12-21 (tag/deposit) | Corrected paper/evidence; 41 scripts; 27 F-log; 1,591 claims; TRL 3–4 | [Zenodo](https://zenodo.org/records/25464249) · DOI `10.5281/zenodo.25464249` |
| v0.3.0 | 2026-12-19 | GitHub pre-release only; **never deposited**; superseded by v0.3.1 | GitHub Release (pre-release) |
| v0.2.3 | 2026-11-03 | Previous citable version | DOI `10.5281/zenodo.23931553` |

## 8. Updating this roadmap

1. Change the relevant workstream and the “last reviewed” date.
2. If a component's maturity changed, update `docs/trl/trl-status.json` and run `python3 docs/trl/render_trl.py --write`.
3. Keep the README Roadmap section in sync; it is a compact view of this file.
4. On a release, add a row to §7 and follow the release checklist in W5.

**Related:** [TRL register](trl/README.md) · [implementation plan](architecture/implementation-plan.md) · [open items](audit/open-items.md) · [paper](paper/main.tex) · [verification README](../verification/README.md).
