# Technology readiness (TRL) — v0.3.1

**Assessment date:** 2026-12-21  
**Scope:** v0.3.1  
**Overall:** **TRL 3–4**  
**Type:** Maintainer self-assessment; not an external audit, certification, or investment rating.

Research prototype: the core cryptoeconomic models, Tucker storage, collusion detection, payment rule, data layer and bootstrap remain TRL 3; the M4d admission circuit, the contract/testnet integration and the evidence/CI stack reach TRL 4. No component reaches TRL 5: there is no realistic multi-validator L1 deployment and no external security audit.

## Method

Component-level TRL on the NASA/DoD 1-9 scale. TRL 3 = experimental proof of concept; TRL 4 = component validated in a laboratory setting; TRL 5 = component validated in a relevant environment. Every row is linked to committed evidence; ratings are judgments, not measurements.

This register is a living document: the JSON file is the source of truth, the tables are generated, and CI fails if the generated views are stale. See [Updating this register](#updating-this-register).

## Component assessment

| Component | TRL | Evidence in v0.3.1 | Gap to TRL 5 / next gate |
|---|---:|---|---|
| Reputation dynamics (CIR + jumps) | TRL 3 | Pathwise positivity is analytic under Feller and multiplicative jumps y in (0,1]; MFPT and stationary distribution are checked by numerical integration and Monte Carlo (e.g. 50,000 paths x 2,500 steps in the stationary test); F-027 separates the analytic result from the illustrative clipped simulation. | Parameters (alpha, Rbar, sigma0, lambda, Feller margin) are synthetic; calibration against real multi-chain validator data and out-of-sample validation are missing. **Next gate:** Calibrate and validate CIR/jump parameters on real multi-chain validator data. |
| Tensor compression (Tucker / HOSVD) | TRL 3 | HOSVD compresses 500 entries to 146 (70.8% storage reduction; 3.4247x); clean blocky tensor reconstructs to <1e-14 at rank (4,5,5), noisy blocky to 12.9907%, while the reference rank (4,3,3) leaves 50.5160% on clean blocky; 200 noisy draws give ratio [0.848, 0.938], mean 0.892. Tucker is not used in the security path. | No real reputation tensor has been tested; the reference rank fails the synthetic blocky case, and the rank/block structure of real multi-chain scores is unknown. **Next gate:** Test rank selection and block structure on real reputation tensors. |
| ZK threshold admission (M4d circuit) | TRL 4 | M4d has 4,827 constraints and proves a per-validator Poseidon leaf in the epoch root with T(i) < 1; a development-key verifier is installed on Fuji and admitted one validator (2026-12-16). V3 (94,438 constraints, global floor norm) is an earlier measured design; recursion is deferred. | No trusted setup/ceremony; R1CS not frozen; no external circuit audit; development key and four public inputs; only one validator; M4d proves a leaf, not the global norm. Per-entry Keccak inclusion is cheaper (<=6,990 gas contract execution; 15,072 all-in in a batch) than verifyThreshold (247,211 warm / 306,253 cold); the ZK value case must come from aggregation/recursion or privacy, which are not demonstrated. T2 model (2026-12-22): cold verifyThreshold 306,253 vs 15,072 all-in inclusion (20.32x); end-to-end admission scenario 3.80x; recursion break-even K>=17 at the unmeasured ~250k estimate. Batch verification prototype (T2c): linear, 136k gas/proof at K=64, ~9x inclusion; recursion not implemented. Privacy prototype (T2e): hidden norm +834 constraints; breaks current fee S_f(T) without payment redesign; no on-chain verifier measured. **Next gate:** Trusted setup, freeze R1CS, external circuit audit, production key. |
| Collusion detection (RMT / modularity) | TRL 3 | Rust detector uses the modularity matrix B; null q99 = 9.0542 with N_H0 = 2,000; the lowest TPR is 0.972 for one clique of size 20 (N_H1 = 500; Wilson 95% CI [0.954, 0.983]), and the other four simulated configurations are 1.000. Heavy-tail nulls break the threshold structurally (F-019 to F-021); the detection boundary below m=20 is not located. | Alerts are not wired to reputation or sanctions; calibration is on synthetic graphs; heavy-tail robustness and a real-graph false-positive assessment are missing. **Next gate:** Real-graph calibration, heavy-tail-robust detector, alert-to-sanction path. |
| Payment rule and mechanism design | TRL 3 | The posted price is a saturated uniform price; the admissible IR-saturating optimum is F0*_adm = 23/300 = 0.07667 at (omega_max, Theta_r), derived exactly and checked with N = 1,000 seeded validators. The deployed manager uses F0* = 0.05, an IR-safe lower bound; at 0.06 no admitted type in the sample violates IR. | The deployed contract uses the conservative 0.05; there is no empirical demand/entry elasticity, no dynamic incentive model, and no real fee experiment. **Next gate:** Decide/deploy 0.07667 versus 0.05; model demand and entry incentives. |
| Data layer and fraud proofs | TRL 3 | Rust ingestion and adjudication are implemented (src/datalayer/src/ingestion.rs); the audit equilibrium is evaluated by Monte Carlo conditional on n*; registry, manager and vault are deployed on Fuji. The data layer reports and the manager acts. P-12 (declared changedEntries, tensor delta unverified) and P-21 (no age/re-attestation for an unchanged leaf) remain open; v1 does not attribute a fraudulent leaf to a validator. | Delta binding (P-12), leaf age/re-attestation (P-21), direct validator attribution and on-chain slashing path from a report; no realistic multi-validator data layer. **Next gate:** Bind delta, add age rule, attribute fraud to validators, wire reports to slashing. |
| Bootstrap dynamics (net_gain) | TRL 3 | Simulation over 500 epochs (seed 42), N_MAX = 100, N_INIT = 10, entry rate 0.03, activity LogNormal(0, 0.5) fixed after entry. hybrid_no_decay reduces mean stake to 0.7764 (22.4%; median 0.7714); hybrid_decay reduces it by 16.1%. The earlier 37% saturating-model claim is corrected (F-016). | Activity is synthetic and fixed after entry; no real validator activity distribution, no out-of-sample test, and other gain/decay forms are not calibrated. **Next gate:** Empirical activity distributions and longitudinal validation. |
| Contracts and Avalanche integration | TRL 4 | Foundry: 16 suites, 355 passed / 0 failed / 0 skipped with a Fuji RPC, and 354 passed / 0 failed / 1 skipped offline; deep invariant profile 24/24 at runs=512, depth=256 (fuzzing, not proof; N=20/11 effective-action sample). Fuji run 2026-12-16: development key, mock token, one validator, epoch 0, admission and slash via a test-key 2-of-3 Safe (third owner not documented). Teleporter/AWM is offline only; no external audit. | No multi-validator deployment in a real L1; Teleporter/AWM transport and cross-subnet latency are unmeasured; production keys/roles and external contract audit are missing. The identity/Sybil layer is assumed, not provided; a semi-permissioned/institutional L1 may be the first viable profile, but it is a hypothesis to test, not a protocol property. Identity/Sybil threat model drafted in docs/research/identity-sybil.md; semi-permissioned/institutional profile is a hypothesis. **Next gate:** Multi-validator L1, deploy Teleporter/AWM and measure latency, external audit. |
| Verification and CI governance | TRL 4 | 41 reproducible scripts, 41 outputs reproduced with 0 differences, 17/17 audit-gate checks, 27 F-log entries and 1,591 registered claims; anchored evidence chain with OTS confirmed in Bitcoin (blocks 981106, 981112, 981114). Bounded Halmos PASS for one actor (five-actor open); seven Lean 4 algebraic theorems in the separate ilichb/diamond-lean repository (not a protocol formalization, not anchored here). External security audit pending. | Five-actor symbolic verification and a protocol-level Lean formalization; external security audit; independent reproduction; OTS confirmed in Bitcoin (blocks 981106/981112/981114). Registered claims are not all script claims: some are declared references or design parameters. **Next gate:** Five-actor Halmos, external security audit, protocol-level formalization. |

### Evidence links

- **Reputation dynamics (CIR + jumps)**: [docs/paper/main.tex#sec:reputation](../../docs/paper/main.tex#sec:reputation); [verification/stochastics/sim_positivity.py](../../verification/stochastics/sim_positivity.py); [verification/stochastics/mfpt_jump_diffusion.py](../../verification/stochastics/mfpt_jump_diffusion.py); [verification/stochastics/stationary_stats.py](../../verification/stochastics/stationary_stats.py); [docs/audit/numerical-verification.md](../../docs/audit/numerical-verification.md)
- **Tensor compression (Tucker / HOSVD)**: [docs/paper/main.tex#sec:tensor](../../docs/paper/main.tex#sec:tensor); [verification/tensor/tucker_analysis.py](../../verification/tensor/tucker_analysis.py); [verification/baseline_verified/tucker_analysis_output.txt](../../verification/baseline_verified/tucker_analysis_output.txt)
- **ZK threshold admission (M4d circuit)**: [docs/paper/main.tex#sec:zk](../../docs/paper/main.tex#sec:zk); [docs/audit/fuji-20261216.md](../../docs/audit/fuji-20261216.md); [docs/audit/evidence/2026-12-17-m4d-constraints.md](../../docs/audit/evidence/2026-12-17-m4d-constraints.md); [integrations/avalanche/test/M4dRealKey.t.sol](../../integrations/avalanche/test/M4dRealKey.t.sol)
- **Collusion detection (RMT / modularity)**: [docs/paper/main.tex#sec:collusion](../../docs/paper/main.tex#sec:collusion); [verification/rmt/calibration_modularity.py](../../verification/rmt/calibration_modularity.py); [src/rmt](../../src/rmt); [docs/audit/numerical-verification.md](../../docs/audit/numerical-verification.md)
- **Payment rule and mechanism design**: [docs/paper/main.tex#sec:payment](../../docs/paper/main.tex#sec:payment); [verification/mechanism/admissible_fee.py](../../verification/mechanism/admissible_fee.py); [verification/baseline_verified/admissible_fee_output.txt](../../verification/baseline_verified/admissible_fee_output.txt); [integrations/avalanche/contracts/AVIPValidatorManager.sol](../../integrations/avalanche/contracts/AVIPValidatorManager.sol)
- **Data layer and fraud proofs**: [docs/paper/main.tex#sec:datalayer](../../docs/paper/main.tex#sec:datalayer); [src/datalayer/src/ingestion.rs](../../src/datalayer/src/ingestion.rs); [verification/data-layer/simulate_data_layer_v3.py](../../verification/data-layer/simulate_data_layer_v3.py); [docs/audit/fuji-20261216.md](../../docs/audit/fuji-20261216.md)
- **Bootstrap dynamics (net_gain)**: [docs/paper/main.tex#sec:bootstrap](../../docs/paper/main.tex#sec:bootstrap); [verification/bootstrap/simulate_bootstrap_net_gain.py](../../verification/bootstrap/simulate_bootstrap_net_gain.py); [verification/bootstrap/compare_reputation_models_reference.py](../../verification/bootstrap/compare_reputation_models_reference.py); [docs/audit/numerical-verification.md](../../docs/audit/numerical-verification.md)
- **Contracts and Avalanche integration**: [docs/audit/fuji-20261216.md](../../docs/audit/fuji-20261216.md); [docs/audit/evidence/2026-12-17-safefork-gap3.md](../../docs/audit/evidence/2026-12-17-safefork-gap3.md); [docs/audit/test-registry/TR-003.md](../../docs/audit/test-registry/TR-003.md); [integrations/avalanche/contracts/AVIPRegistry.sol](../../integrations/avalanche/contracts/AVIPRegistry.sol)
- **Verification and CI governance**: [verification/README.md](../../verification/README.md); [docs/audit/numerical-verification.md](../../docs/audit/numerical-verification.md); [docs/audit/anchor-receipts.md](../../docs/audit/anchor-receipts.md); [docs/audit/evidence/2026-12-19-halmos-boundary.md](../../docs/audit/evidence/2026-12-19-halmos-boundary.md); [https://github.com/ilichb/diamond-lean](https://github.com/ilichb/diamond-lean)

## Critical path to TRL 5

TRL 5 requires validation in a relevant environment. The following gates are derived from the paper's stated limits and the repository's open items; they are not a promise of a schedule.

1. **Real multi-validator Avalanche L1** — Deploy to a real L1 with multiple independent validators, real stake/token and production keys; activate Teleporter/AWM and measure cross-subnet latency.  
   *Exit criterion:* At least two independent validators admitted, live transport, measured latency, no development key and no test-only Safe..
2. **Close data-layer and execution gaps** — Bind the declared change count to the committed roots (P-12); add an age/re-attestation rule (P-21); attribute a fraudulent leaf to its validator; wire collusion alerts and fraud reports to effective sanctions.  
   *Exit criterion:* On-chain delta binding and validator attribution, plus a tested alert-to-sanction path..
3. **Production cryptography and external security audit** — Run the Groth16 trusted setup/ceremony, freeze the R1CS, audit the circuit and contracts externally, and remove centralized roles.  
   *Exit criterion:* Ceremony transcript, frozen R1CS, independent audit reports and no test keys..
4. **Empirical calibration** — Calibrate CIR/jump, activity, payment, tensor rank and collusion parameters on real multi-chain validator data; test out of sample.  
   *Exit criterion:* Out-of-sample calibration and replication on real graphs, tensors and validator histories..

## Limitations of this assessment

- TRL is a technology-maturity scale, not a security audit, a quality score, or an investment rating.
- This is a maintainer self-assessment of v0.3.1; it has not been reviewed by an external auditor.
- The protocol is testnet-only; no mainnet deployment, ceremony key, production verifier, or external security audit is claimed.
- Whether the mechanism preserves the Cost of Attack is an open question (paper sections 7 and 10).
- Registered claims include reference and design rows; only script-backed claims have deterministic outputs.

## History

| Date | Release | Overall | TRL 4 components | TRL 3 components |
|---|---|---|---|---|
| 2026-12-21 | v0.3.1 | TRL 3–4 | ZK threshold admission (M4d circuit), Contracts and Avalanche integration, Verification and CI governance | Reputation dynamics (CIR + jumps), Tensor compression (Tucker / HOSVD), Collusion detection (RMT / modularity), Payment rule and mechanism design, Data layer and fraud proofs, Bootstrap dynamics (net_gain) |

Earlier releases are not retroactively re-scored. The baseline assessment starts at v0.3.1; future releases append a row to `history` after re-review.

## Updating this register

1. Edit `docs/trl/trl-status.json` (component level, evidence, gap, next gate, references, date, and a new `history` row for a release).
2. Run `python3 docs/trl/render_trl.py --write` to regenerate this file and the compact block in the root `README.md`.
3. Run `python3 docs/trl/render_trl.py --check`; CI runs the same check on every change to `docs/trl/` or `README.md`.

The renderer validates TRL ranges, unique component IDs, evidence paths, history consistency, and the root README markers. It does not judge whether a TRL rating is correct; that review is the maintainer's and, for a future audit, an external reviewer's.
