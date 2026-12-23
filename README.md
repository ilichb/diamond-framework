<div align="center">

# 💎 Diamond Framework

**Reputation-Weighted Validator Selection via Verifiable Non-Transferable Reputation**

[![Status: research in progress](https://img.shields.io/badge/status-research%20in%20progress-yellow)](#status)
[![Code license: MIT](https://img.shields.io/badge/code%20license-MIT-blue)](LICENSE)
[![Paper license: CC BY 4.0](https://img.shields.io/badge/paper%20license-CC%20BY%204.0-lightgrey)](docs/paper/LICENSE)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25464249.svg)](https://doi.org/10.5281/zenodo.25464249)
[![Python 3.10+](https://img.shields.io/badge/python-3.10%2B-blue)](verification)
[![Solidity 0.8.33](https://img.shields.io/badge/solidity-0.8.33-blue)](integrations/avalanche)
[![Paper: v0.3.1](https://img.shields.io/badge/paper-v0.3.1-brightgreen)](https://doi.org/10.5281/zenodo.25464249)

[Overview](#overview) · [Status](#status) · [TRL](#technology-readiness-trl) · [Repository layout](#repository-layout) ·
[Reproducibility](#reproducibility) · [Falsification log](#falsification-log) ·
[Architecture](#architecture) · [Roadmap](#roadmap) · [Contributing](#contributing)

</div>

---

## Overview

The **Diamond Framework** is a cryptoeconomic protocol that replaces a fraction of the
financial stake required to become a Proof-of-Stake validator with **verifiable,
non-transferable reputation**. The goal is to lower the entry barrier for honest but
capital-constrained validators by discounting the stake the rule requires. Whether this
preserves the network's **Cost of Attack** is an open question in v0.3.1 (paper §7 and
§10), not a claim of this release.

The core insight is an opportunity-cost argument:

> A validator with a long, verifiable history faces a large opportunity cost if it
> misbehaves, because destruction of its reputation eliminates all future income
> streams. That forfeited stream can serve as **partial collateral**.

### Design principles

| Principle | What it means in the protocol |
|-----------|-------------------------------|
| **Non-transferable** | Reputation cannot be bought, sold, or delegated in the reputation state. It accrues to a validator's own verifiable history. v1 assumes an identity layer rather than providing one: selling a signing key would transfer the income stream even though the token cannot be transferred (paper §10). |
| **Verifiable** | Possession is proven with V3/Groth16 threshold proofs in the delivered circuit (measured; a development-key verifier is deployed on Fuji, no ceremony key is), and the statement binds the validator address, so a proof cannot be replayed for another address. Proving it does not remove trust in the roles below. |
| **Partial** | Reputation never replaces stake entirely. A capital floor remains, so the financial component is bounded below by capital; the full Cost of Attack is not established in this version. |
| **Out of the security path by default** | Research tooling that only reduces cost (e.g. tensor compression) never decides admission or slashing. |

### Trust assumptions in v1

v1 does not remove trust; it places it in five roles, all of them visible in the contracts (paper §10.2):

| Role | What it can do | Why it is a trust anchor |
|------|----------------|--------------------------|
| `sequencer` | The only address that may publish commitments. The root that `admit` reads is the one this role posts. | Admission is only as sound as the published root. |
| `guardian` | The only address that may propose a change of `sequencer` or of `verifier`; the change takes effect after `CHANGE_DELAY = 2 days`, and executing it is permissionless. | A compromised guardian can install a verifier that returns `true` for any proof. The guardian is immutable and there is no rotation path yet. |
| `slashAuthority` | The only address that may slash, and a slash debits the validator's whole recorded stake. | The debit is not adjudicated by an on-chain court; it is authorised by this role. In the Fuji phase-2 deployment it is a 2-of-3 Safe. |
| `NOTIFIER` of the slashing channel | The only address that may request a cross-chain slash. | The destination executes without re-checking the fraud; the reference M7d report uses an EOA. |
| `verifier` | Verifies the admission statement for a given validator. | It is mutable by design, so a circuit defect does not force a registry redeploy. In the Fuji phase-2 deployment a development-key verifier was announced on 2026-10-24 and installed on 2026-10-26 by `executeVerifierChange`; `verifyThreshold` still reverts `UnknownEpoch` because no commitment is posted. No ceremony key exists, so the deployed key certifies nothing worth trusting. |

### Non-goals

- **Not a finished protocol.** Sections 2 through 11 are written; each closes with a summary table and each claim is labelled with its status: `Verified` (reproduced by the author, not independently audited), `Measured`, `Estimated`, `Design`, or `Deferred`. The remaining open items are consolidated in §10 and tracked in the [roadmap](docs/roadmap.md): external audit, multi-validator L1/Teleporter, delta binding (P-12), leaf age (P-21), validator attribution, empirical calibration, the production verifier/ceremony, five-actor Halmos, identity/Sybil assumptions, and ZK-vs-inclusion prototyping (Option A selected for prototyping; the delivered path remains M4d). The v0.3.1 anchor OTS is confirmed in Bitcoin (blocks 981106/981112/981114). The [research agenda](docs/research/README.md) turns the three adoption tensions into tests.
- **Not audited.** No external security review has been performed, and there is no mainnet deployment. Fuji phase 2 (chain 43113) is a testnet deployment only. The external audit is the one item the project cannot do for itself; the funding approach prepared for it, addressed to the Avalanche research programme, lives in [`docs/grants/`](docs/grants/) — the programme's call closed on 2026-10-24, so the package stands as the record of the ask, ready to send unchanged if it reopens — and is deliberately kept **out** of the paper and out of the anchor.
- **Partially machine-checked.** Seven algebraic models are checked in Lean 4 in the separate public repository [`ilichb/diamond-lean`](https://github.com/ilichb/diamond-lean); this is not a formalization of the full protocol, the RMT detector, the circuit or the contracts. The protocol and security arguments remain mathematical.
- **Not a production implementation.** The off-chain components under `src/` (`reputation/`,
  `rmt/`, `zk/`, `datalayer/`) are built and tested against their own design notes, but they
  are research code: the protocol's Fuji phase 2 is deployed, nothing has been audited, and the V3 circuit is measured, the on-chain verifier carries a development key (no ceremony), and the
  recursive option is deferred. What exists, what is missing and in what order it is
  being built is in
  [`docs/architecture/implementation-plan.md`](docs/architecture/implementation-plan.md).

---

## Status

> **Repository status:** research in progress. The tree, the paper and the verification
> scripts are published incrementally. Every number marked measured or `Verified`
> (reproduced by the author) in the table below is published together with the script
> that produces it; estimates are labelled, per [CONTRIBUTING.md](CONTRIBUTING.md).

| Component | Result | Verification artifact |
|-----------|--------|-----------------------|
| Reputation dynamics | Analytic positivity under multiplicative jumps; single-set clipped MC illustrative | [`verification/stochastics/`](verification/stochastics) |
| Tensor compression | Tucker reduces storage by 70.8%; **not** used in the security path | [`verification/`](verification) |
| ZK threshold proof | **Measured** — V3/Groth16: 94,438 constraints, median 3.994 s proving, 128 B compressed proof (256 B on-chain); the circuit installed in the Fuji registry is M4d: 4,827 constraints, four public inputs (ic = 5); original circuit unsound; development-key verifier on Fuji, no ceremony key | [`src/zk/`](src/zk), [`verification/zk/`](verification/zk) |
| RMT collusion detection | Modularity matrix; TPR characterized for cliques | [`verification/rmt/`](verification/rmt) |
| Data layer / fraud proofs | Equilibrium `n* = floor(B/B*)`; attacker profit `-502` (seed-42 mean with `S_slash = 10`; model bookkeeping, not an executable loss) | [`verification/data-layer/`](verification/data-layer) |
| Bootstrap dynamics | Verified — δ/g sweep: R_std peaks at δ/g = 1.5 (0.0424, five seeds); 1.0–2.0 form a plateau | [`verification/bootstrap/`](verification/bootstrap) |
| Mechanism design (payment) | Posted price; deployed F0*=0.05 is an IR-safe lower bound; admissible optimum 0.07667 | [`verification/mechanism/`](verification/mechanism) |
| Avalanche integration | **Partial** — two Fuji testnet deployments. The original phase-2 set (2026-10-23) has a development-key verifier and no epoch. A separate 2026-12-16 run deployed new registry/vault/manager, posted epoch 0, admitted one validator, exercised the negative checks and executed a 2-of-3 Safe slash; see [`docs/audit/fuji-20261216.md`](docs/audit/fuji-20261216.md). Development key, mock token, one validator; no transport; no mainnet. | [`integrations/avalanche/contracts/`](integrations/avalanche/contracts) |

Rows without a **Partial**/**Pending** marker carry numerical backing in the paper's
verification program; claims in the paper without numerical backing are marked
`[CONJECTURE]`.

### Fuji run — 2026-12-16

A fresh testnet deployment (`AVIPRegistry 0x7705…97B3`, `AVIPStakeVault 0xED30…D48f`,
`AVIPValidatorManager 0xaDb9…7674`) with guardian `0xE600…8265` executed the
complete path with the existing M4d development-key verifier and MockBurnableERC20:
epoch 0, one admission for `0xD347…2F83`, the negative checks and a 2-of-3 Safe
slash. The full transaction record and limits are in
[`docs/audit/fuji-20261216.md`](docs/audit/fuji-20261216.md). This is a testnet
demonstration, not a production deployment; the original phase-2 set remains as
history.

---

## Technology readiness (TRL)

<!-- TRL:START -->
**Overall: TRL 3–4** — Research prototype: the core cryptoeconomic models, Tucker storage, collusion detection, payment rule, data layer and bootstrap remain TRL 3; the M4d admission circuit, the contract/testnet integration and the evidence/CI stack reach TRL 4. No component reaches TRL 5: there is no realistic multi-validator L1 deployment and no external security audit.

| Component | TRL | Next gate |
|---|---:|---|
| Reputation dynamics (CIR + jumps) | TRL 3 | Calibrate and validate CIR/jump parameters on real multi-chain validator data |
| Tensor compression (Tucker / HOSVD) | TRL 3 | Test rank selection and block structure on real reputation tensors |
| ZK threshold admission (M4d circuit) | TRL 4 | Trusted setup, freeze R1CS, external circuit audit, production key |
| Collusion detection (RMT / modularity) | TRL 3 | Real-graph calibration, heavy-tail-robust detector, alert-to-sanction path |
| Payment rule and mechanism design | TRL 3 | Decide/deploy 0.07667 versus 0.05; model demand and entry incentives |
| Data layer and fraud proofs | TRL 3 | Bind delta, add age rule, attribute fraud to validators, wire reports to slashing |
| Bootstrap dynamics (net_gain) | TRL 3 | Empirical activity distributions and longitudinal validation |
| Contracts and Avalanche integration | TRL 4 | Multi-validator L1, deploy Teleporter/AWM and measure latency, external audit |
| Verification and CI governance | TRL 4 | Five-actor Halmos, external security audit, protocol-level formalization |

Full evidence, gaps, critical path and method: [`docs/trl/README.md`](docs/trl/README.md) · source of truth: [`docs/trl/trl-status.json`](docs/trl/trl-status.json). Self-assessment as of 2026-12-21; not an external audit. See [limitations](docs/trl/README.md#limitations-of-this-assessment) and [§7/§10](docs/paper/main.tex).
<!-- TRL:END -->

---

## Reviewer packet

See [`docs/reviewer-packet.md`](docs/reviewer-packet.md) for the one-page state, reproduction commands, evidence map, known limits and questions for Avalanche developers.

## Repository layout

```
diamond-framework/
├── docs/
│   ├── architecture/     # design notes (Avalanche integration, ACP-77, Teleporter/AWM)
│   ├── audit/            # numerical verification log + falsification history
│   ├── trl/              # technology-readiness register (JSON source + generated table)
│   ├── roadmap.md        # current roadmap, workstreams and TRL critical path
│   ├── research/         # research agenda: identity/Sybil, ZK economics, punishment loop
│   ├── grants/           # funding ask for the external audit (outside the anchor)
│   └── paper/            # theoretical paper (PDF / LaTeX)
├── integrations/
│   └── avalanche/        # chain integration (Foundry, solc 0.8.33)
│       ├── benchmarks/   # gas benchmarks (separate Foundry project)
│       ├── contracts/    # on-chain code (registry, manager, verifiers, M7d transport)
│       └── scripts/      # deployment scripts (offline dry run; Fuji phase 2 deployed)
├── src/                  # off-chain layers (Rust, built and tested offline)
│   ├── datalayer/        # audit equilibrium + ingestion formula (M7b)
│   ├── reputation/       # reputation dynamics
│   ├── rmt/              # spectral collusion detection
│   └── zk/               # threshold proof circuits
├── verification/         # one script per quantitative claim
│   ├── stochastics/      # sim_positivity.py
│   ├── mechanism/        # frobenius_counterexample.py
│   ├── zk/               # soundness_zk_check.py
│   ├── rmt/              # calibration_modularity.py
│   ├── data-layer/       # simulate_data_layer_v3.py
│   └── bootstrap/
├── CITATION.cff
├── CONTRIBUTING.md
├── LICENSE
└── README.md
```

---

## Reproducibility

### Method

1. **Every quantitative claim that is not labelled as an estimate, design choice, or conjecture requires a script.** If such a number appears in a document, the
   script that produced it lives in `verification/`.
2. **Every script states its sample size.** Monte Carlo runs declare `N_REPLICATES`;
   empirical quantiles declare the estimation method (empirical, Wilson, etc.).
3. **Every script is reproducible.** Runs are deterministic given a seed, and the seed is
   declared in the output.
4. **Conjectures are labelled `[CONJECTURE]`** in the paper.

Each script prints its parameters, its sample size, its seed and its result summary.
Result summaries are committed next to the script; raw `.csv` / `.npy` / `.pkl` dumps are
git-ignored.

**Determinism evidence.** `verification/fase1_determinism_evidence.txt` preserves the
three historical `COMPARED 35` lines for the 2026-10-06 frozen baseline and appends
the current full comparison `COMPARED 41 DIFFERENCES 0` against
`verification/baseline_verified` (2026-12-20). `G3` requires an existing non-empty evidence
log with that exact 41-output coverage and zero `DRIFT`; the previous 35/38 coverage gap
is closed. The 41 scripts are exactly those listed in `verification/output_manifest.txt`
(41 lines) and hashed in `verification/output_manifest.sha256`.

### Quickstart

```bash
git clone https://github.com/ilichb/diamond-framework.git
cd diamond-framework/verification
pip install -r requirements.txt

python stochastics/sim_positivity.py
python mechanism/frobenius_counterexample.py
python zk/soundness_zk_check.py
python rmt/calibration_modularity.py
python data-layer/simulate_data_layer_v3.py
```

The five scripts above write their outputs to `verification/*/results/`.

### Chain of custody

The suite is closed over its own documents, so a claim can be re-derived rather than trusted.
[`verification/audit-gate.sh`](verification/audit-gate.sh) runs the eleven checks (G1–G11) that
hold the tree together;
[`verification/fase0_anchor.sh`](verification/fase0_anchor.sh) derives the root of
[`verification/anchor_root.sha256`](verification/anchor_root.sha256), which commits the eleven
files of the chain — this paper among them — so that no document of the chain can be edited
without invalidating the root.

That root is then timestamped **outside** the repository with OpenTimestamps, so the state of
the audit is witnessed by something the project does not control. The receipts, the blocks they
are aggregated into, and the command that derives each value live in
[`docs/audit/anchor-receipts.md`](docs/audit/anchor-receipts.md), deliberately *outside* the
root: a receipt sealed inside it would be circular. Bitcoin appears only as that external
witness — it plays no part in the protocol, which targets Avalanche. A change to any of the eleven
files invalidates the seal and requires re-anchoring. The reproducible evidence registry is
[`docs/audit/test-registry.md`](docs/audit/test-registry.md); it links to the
neutral numerical and test-evidence records.

---

## Falsification log

This project documents its own error correction. The history of claims that were made,
tested and either confirmed or refuted lives in
[`docs/audit/numerical-verification.md`](docs/audit/numerical-verification.md), and the
content audit of `docs/paper/main.tex` is recorded as a worksheet in
[`docs/audit/content-audit-pending.md`](docs/audit/content-audit-pending.md) — 50
findings (C-01…C-50), all closed, with the script or edit that closed each one. Notable
corrections so far:

| Original claim | Correction | Why it changed |
|----------------|------------|----------------|
| 4.7% of trajectories go negative | **40.58%** | The early simulation claim was fabricated: it was presented as the result of a simulation that was never run. With standard parameters the real figure is 40.58%. |
| RMT collusion test on `A_sym` | **Modularity matrix** `B = W - dd^T/(2m)` | Normalized adjacency attenuates cliques: TPR **0.972 vs 0.033** (29.2×) for a single clique of size 20. |
| Tracy–Widom threshold | **Empirically calibrated quantiles** | The theoretical TW threshold is not applicable to sparse heavy-tailed collaboration graphs. |
| Myerson optimal auction rule | **Misapplied; rejected** | F-006: the allocation is independent of the private cost ω, so there is no revelation game. The adopted rule is a saturated **uniform posted price** `F₀*`, not a Myerson auction. F-004 is only the Frobenius-norm projection test. |

If you find a claim that is not reproducible, open an issue with the label `falsification`.
We will correct the claim or remove it.

---

## Architecture

The protocol integrates with Avalanche through:

- **ACP-77 Subnet L1** — validators are admitted to the Subnet based on hybrid collateral.
- **Teleporter / AWM** — reputation commitments propagate cross-subnet.
- **EVM precompiles** — Groth16 verification for ZK threshold proofs.

See [`docs/architecture/`](docs/architecture) for the design notes. For reviewers, start with the [parameter reference](docs/architecture/parameters.md) (what each value does and how it varies) and the [contract traceability](docs/architecture/contract-traceability.md) (milestones/plan/audit IDs moved out of code). The code under
[`integrations/avalanche/`](integrations/avalanche) has **no mainnet deployment** and
has **not** been audited. Fuji has two testnet deployments: the original phase-2
set (2026-10-23) remains at `UnknownEpoch`; the 2026-12-16 run exercised epoch 0,
one admission and a Safe slash, and is recorded in
[`docs/audit/fuji-20261216.md`](docs/audit/fuji-20261216.md). There is no transport.

---

## Roadmap

**Current release:** v0.3.1 (artifact 2026-12-20; tag/deposit 2026-12-21) · **TRL:** 3–4 ([assessment](docs/trl/README.md)) · **Full roadmap:** [`docs/roadmap.md`](docs/roadmap.md).

v0.3.1 closed the paper/repository consistency audit (7 P0, 27 P1), shipped 41 reproducible scripts, 27 F-log entries and 1,591 registered claims, passed the 17/17 gate and 41/41 CI reproduction, and deposited the paper (DOI `10.5281/zenodo.25464249`). What follows is the post-v0.3.1 plan; no dates are promised.

| Workstream | State at v0.3.1 | Next gate |
|---|---|---|
| **W1** Data layer, freshness, attribution | P-12 (delta binding) and P-21 (age of unchanged leaf) open; `changedEntries` is declared; v1 does not attribute a fraudulent leaf to a validator | Bind delta, add age/re-attestation, attribute fraud, wire alerts/reports to sanctions |
| **W2** Realistic multi-validator L1 | Fuji dev-key, mock token, one validator; Teleporter/AWM offline only; identity/Sybil layer assumed, not provided | Multi-validator Avalanche L1, live transport, measured latency, production keys; identity threat model and deployment profile |
| **W3** Production crypto and audit | M4d dev-key verifier, R1CS candidate, no ceremony; Halmos one-actor PASS; external audit not started; per-entry inclusion is cheaper than Groth16; **T2 closeout proposal (DEC-13 pending owner confirmation)** ([closeout](docs/research/T2-closeout.md)); **Option A selected for prototyping** (T2g full flow v2: 139,049 cold / 126,540 warm vs 395,255 / 329,682 M4d; P-12 frontier + P-21 age prototypes) | Trusted setup/ceremony, freeze R1CS, external audits, five-actor Halmos; prototype Option A end-to-end (D-7, full manager, audit) and decide before any release; recursion/privacy unproven |
| **W4** Empirical calibration | Synthetic/reference CIR, activity, tensor, graphs and demand; fee `0.05` lower bound vs `0.07667` optimum | Real multi-chain data calibration, out-of-sample tests, fee decision |
| **W5** Evidence operations | 41 scripts, 27 F-log, 1,591 claims, gate 17/17, anchor + OTS **confirmed in Bitcoin** (blocks 981106/981112/981114), Zenodo deposited; arXiv not submitted | Keep chain current; next release when W1–W4 produce new claims/code |

**Critical path to TRL 5:** real multi-validator L1 + live Teleporter/AWM; data-layer binding/age/attribution; trusted setup + external audits; empirical calibration. No component is TRL 5 today.

**Out of scope / non-goals:** mainnet before the relevant gates and external audit; token sale, emissions or incentive launch; recursive SNARK as delivered path; claiming the Cost of Attack is preserved. See [`docs/roadmap.md`](docs/roadmap.md) for exit criteria, open decisions and release history, and [`docs/research/README.md`](docs/research/README.md) for the identity/Sybil, ZK-vs-inclusion and punishment-loop research agenda.

---

## Paper

The paper source is [`docs/paper/main.tex`](docs/paper/main.tex) (LaTeX). Ten of the eleven
sections close with a "Summary of the Section" table — every one but the Introduction. Its
second column, headed `Status` everywhere except in the Limitations table, which calls it
`Category`, records the nature of each claim rather than a pass/fail: `Verified`,
`Measured` (once `Measured + estimate`), `Estimated` (once `Estimate`), `Arithmetic`,
`Analytical`, `Logical`, `Design`, `Selection`, `Method`, `Deferred`, `Conjecture`. The
Conclusion's table also uses that column for repository-level items: `Open`,
`Not performed`, `27 entries`. The third column names the backing script, source path
or section — `---` when there is none. Claims that resist measurement are marked
`[CONJECTURE]` in the prose. The paper closes with an appendix, *Reproduction Protocol*: it
states the chain of custody end to end and pins the outputs of the suite in the order of the
closed list of the manifest.

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The four core rules:

1. Every quantitative claim not labelled as an estimate, design choice, or conjecture requires a script.
2. Every script requires a stated sample size.
3. Every script requires reproducible output (with a declared seed).
4. Conjectures must be labelled `[CONJECTURE]`.

Changes to [`integrations/avalanche/`](integrations/avalanche) additionally require unit
tests plus an explicit statement of what is tested and what is not.

---

## License

Two licenses, because the code and the paper are reused differently:

- **The repository** — its software, its scripts, its verification suite and its
  documentation — is **MIT**, see [`LICENSE`](LICENSE).
- **The paper** — the manuscript [`docs/paper/main.tex`](docs/paper/main.tex) and
  the frozen PDF snapshots under [`docs/paper/releases/`](docs/paper/releases) —
  is **CC BY 4.0**, see [`docs/paper/LICENSE`](docs/paper/LICENSE).

---

## Citation

**v0.3.1 (2026-12-20) is the current manuscript; GitHub Release:** [https://github.com/ilichb/diamond-framework/releases/tag/v0.3.1](https://github.com/ilichb/diamond-framework/releases/tag/v0.3.1); **Zenodo record (deposited 2026-12-21):** [10.5281/zenodo.25464249](https://doi.org/10.5281/zenodo.25464249).
The artifact of record is the frozen PDF under
[`docs/paper/releases/`](docs/paper/releases) together with the `main.tex` it was
built from. The hashes and correction summary are in
[`v0.3.1-notes.md`](docs/paper/releases/v0.3.1-notes.md).
**v0.3.0 was never deposited** (its GitHub Release is a superseded pre-release;
DOI 25340637 was deleted).

v0.3.1 corrects the v0.3.0 paper after a line-by-line paper/repo audit: freshness
is declared policy, not an on-chain guarantee (P-12/P-21); the admissible fee
optimum is 0.07667 and 0.05 is a lower bound; bootstrap correlation is 0.585 at
the declared selection point; Tucker 200-draw and (4,5,5) evidence is committed;
positivity is analytic plus illustrative simulation; M4d is per-validator leaf,
not global norm. It also incorporates the 2026-12-16 Fuji testnet run (development key, mock token,
one validator), the full Foundry suite (355 passed with RPC; 354 passed, 1 skipped
offline), the deep invariant profile (24/24 at runs=512, depth=256; the effective
action figure is a sample, not an aggregate), a **bounded Halmos PASS** for a
one-actor abstraction (the five-actor model remains open), seven Lean algebraic
models in a separate repository, the AI-use disclosure, and the four evidence
corrections (`26.55`, `<1e-14`, median `3.994 s`, M4d `4,827`). Provenance is
closed over the original 1,286 provenance rows with zero unresolved; the current
registry has 1,591 rows (41 scripts). Mechanically verified literal/rounded values are 488/1,286 (38%),
while 798 are derived, measured, definition/reference, estimate, historical or
errata. "0 unresolved" is not a verification rate. No external audit and no mainnet deployment; limits are stated in the
paper.

**v0.2.3** (2026-11-03) — [10.5281/zenodo.23931553](https://doi.org/10.5281/zenodo.23931553)
— remains citable: its bytes never change. **v0.2.2** (2026-10-25) —
[10.5281/zenodo.23651484](https://doi.org/10.5281/zenodo.23651484) — and **v0.1.0**
(2026-10-12) — [10.5281/zenodo.23268374](https://doi.org/10.5281/zenodo.23268374) —
also stay citable. v0.2.1 was a GitHub Release that was never deposited; v0.2.0 was
tagged without a release and must not be cited.

- v0.3.1 (2026-12-20): [10.5281/zenodo.25464249](https://doi.org/10.5281/zenodo.25464249) — **current, deposited 2026-12-21**
- v0.3.0 (2026-12-19): GitHub pre-release only, **never deposited, superseded**; DOI 25340637 abandoned
- v0.2.3 (2026-11-03): [10.5281/zenodo.23931553](https://doi.org/10.5281/zenodo.23931553) — superseded, still citable
- v0.2.2 (2026-10-25): [10.5281/zenodo.23651484](https://doi.org/10.5281/zenodo.23651484) — superseded, still citable
- v0.1.0 (2026-10-12): [10.5281/zenodo.23268374](https://doi.org/10.5281/zenodo.23268374) — superseded, still citable
- Concept DOI (all versions, resolves to the latest deposit): [10.5281/zenodo.23268373](https://doi.org/10.5281/zenodo.23268373)
- v0.2.1 (2026-10-20): [GitHub Release](https://github.com/ilichb/diamond-framework/releases/tag/v0.2.1), never deposited, superseded

Use the **concept** DOI when the citation should follow whatever the latest
version is; use the **version** DOI when a claim has to be checked against
exactly these bytes.

Machine-readable metadata lives in [`CITATION.cff`](CITATION.cff) and
[`.zenodo.json`](.zenodo.json).

```bibtex
@software{blanco2026diamond,
  author  = {Blanco, Ilich},
  title   = {Diamond Framework: Reputation-Weighted Validator Selection via Verifiable Non-Transferable Reputation},
  year    = {2026},
  version = {0.3.1},
  doi     = {10.5281/zenodo.25464249},
  url     = {https://zenodo.org/records/25464249},
  note    = {Concept DOI 10.5281/zenodo.23268373 resolves to the latest deposited version; v0.3.1 deposited 2026-12-21}
}
```

## Contact

Ilich Blanco — Andromeda Computer. Contact:
[ilichblanco@andromedacomputer.net](mailto:ilichblanco@andromedacomputer.net).
Questions, issues and discussions: use
[GitHub Issues](https://github.com/ilichb/diamond-framework/issues).

<div align="center"><sub>Research in progress — every measured number ships with its script; estimates are labelled.</sub></div>

## AI-use disclosure

This repository was developed with the assistance of AI tools (large language
models) for technical drafting, code generation and review, and analysis. The
author is responsible for the content and for verifying every claim; no
authorship is attributed to AI tools. Numerical results are reproducible from
the committed scripts and locks.

_Disclosure approved by Ilich Blanco, 2026-12-11._
