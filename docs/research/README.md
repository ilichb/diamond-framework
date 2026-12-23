# Research agenda — thesis, adoption tensions and tests

**Last reviewed:** 2026-12-22
**Applies to:** v0.3.1
**T2 closeout proposal (DEC-13 pending owner confirmation):** [T2-closeout.md](T2-closeout.md). **Status:** working research note + isolated prototypes. Nothing here adds claims to the paper or changes the anchored evidence. **Option A (keccak inclusion admission) is selected for prototyping**, not adopted; the delivered admission path remains M4d. The paper and the [roadmap](../roadmap.md) govern where they differ.

This note records what the external read of v0.3.1 got right, what it overstated, and which open questions are worth turning into experiments. It is intentionally shorter than the analysis that prompted it: only claims with a path to a test are kept.

## 1. The economic thesis (what is actually claimed)

The paper's framing is an **admission** argument, not a Cost-of-Attack proof:

- PoS uses one instrument — financial capital — for two jobs: **deterrence** and **admission** ([main.tex §1](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex)).
- Diamond adds reputation as a second instrument **only to admission**. Reputation is a **discount on the stake the rule requires**, not collateral a slash can seize; a capital floor remains; the stake is still locked.
- The opportunity cost of losing future income is the reason reputation can bear weight; reputation is derived from consensus events, is bound to a validator identity, and is non-transferable.
- **Cost of Attack is explicitly open** (§7 and §10); the current release does not claim it is preserved.

Two qualifications matter for any write-up:

1. **“Objective” has a boundary.** The design derives reputation from finalized consensus events, but the reference implementation's `Window` is three event counts with no timestamp/finality field; assigning events to a window and checking finality are the responsibility of the ingestion that supplies the counts ([main.tex §7.1](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex)). The claim is “not peer opinion”, not “finality is enforced”.
2. **Non-transferability is of the reputation state, not the identity.** The protocol assumes an identity layer that makes an identity persistent and costly to recreate; selling a signing key would transfer the income stream even though the reputation token cannot be transferred ([main.tex §10.2](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex); [README trust assumptions](https://github.com/ilichb/diamond-framework#trust-assumptions-in-v1)).

## 2. Three adoption tensions

### T1 — Identity and Sybil resistance (the first market)

The protocol does **not** provide an identity layer; it assumes one. In an open anonymous network, making identities costly to recreate is close to the original centralization problem, and a secondary market for keys or identities is outside the model. The paper says this in §1 and §10.2 and assumes away Sybil control of the source chains in the adversary model.

**Working hypothesis (not a paper claim):** the first credible deployment profile is a **semi-permissioned or institutional Avalanche L1**, where validator identity, key custody and admission are already known and separable from pure token ownership. That is a go-to-market hypothesis, not a property of the protocol; it must be validated against an open-network design before it is presented as a solution.

**Tests:** see [identity-sybil.md](identity-sybil.md) for the threat model, deployment profiles and the key-sale/identity-cost experiments. Exit criterion: an explicit identity model, its assumptions, and what breaks without it.

### T2 — The ZK value case versus inclusion proofs

The paper itself acknowledges the gap ([main.tex §4.5](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex); [§10](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex)):

- Verifying the Groth16 admission statement with the installed four-input key costs **247,211 gas warm / 306,253 gas cold** for `verifyThreshold` (M4d, 4,827 constraints; `verify` alone is ~223–234k). The circuit size does not change the verification gas.
- A `keccak` inclusion proof of one entry through `AVIPRegistry.verifyEntry` costs **at most 6,990 gas** for the contract's own execution at depth 9 and **15,072 gas all-in per inclusion** in a batch.
- The succinctness comparison in §4.5 is against **transmitting the whole tensor**, not against the cheapest per-validator alternative.

So the honest statement is: **for per-validator admission alone, Groth16 is not the cheapest mechanism.** The ZK case must come from something the inclusion proof cannot do — for example, a single proof that aggregates many validators or epochs (recursion/aggregation, currently a deferred benchmark), privacy of sensitive inputs, or a verifiable statement whose inputs are not public. None of those is demonstrated yet.

**T2 result (2026-12-22):** the reproducible model in [zk-economics.md](zk-economics.md) gives **20.32×** cold verification (`306,253 / 15,072`), **3.80×** in a first-order end-to-end admission scenario (`395,255 / 104,074`), and a recursion break-even of **K ≥ 17** under the paper's *unmeasured* ~250k estimate. This is a target to test, not a reason to adopt recursion.

**Tests:** see [zk-economics.md](zk-economics.md) and [`experiments/zk_vs_inclusion.py`](experiments/zk_vs_inclusion.py); next: a concrete aggregation/recursion prototype or privacy use case with measured gas and proving time. Exit criterion: a measured cost/benefit result, or an explicit decision to use inclusion proofs for per-entry admission.

### T3 — Closing the punishment loop

The current release detects and reports more than it can execute:

- The collusion detector is not connected to reputation or sanctions; the on-chain alert channel records a flag and does not move stake; the flag is not consumed by a deployed contract ([main.tex §10.2](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex)).
- The data layer reports and the manager acts; the manager's `slash` is authorised by `slashAuthority`, and in v1 the publisher of a fraudulent leaf is the sequencer, not the validator; **validator attribution is not implemented**.
- **P-12 and P-21 are different gaps:** P-12 is the declared `changedEntries` count not being bound to the committed roots; P-21 is the absence of an age/re-attestation rule for an unchanged fraudulent leaf. P-12 is not an expiry rule.
- The guardian can rotate the sequencer/verifier after a delay; the slash authority is a role (2-of-3 Safe in the Fuji run, with two local test keys and an undocumented third owner); the reference slashing-channel notifier is an EOA.

**Tests:** see [punishment-loop.md](punishment-loop.md) for the attribution/P-12/P-21 design options and adversarial test plan. Exit criterion: an end-to-end report → attribution → effective sanction path, with tests and an audit. The next release number is not committed; W1/W3 in the roadmap own this work.

## 3. Engineering culture: verified strengths and scope

- **F-log:** 27 entries (F-001–F-027); Myerson is F-004/F-006; F-012 (Tucker vs circuit cost), F-018 (eigenvalue statistic), F-019–F-021 (heavy-tail failure), F-023–F-027 (v0.3.1) are good examples of publishing refutations. The unsound **original ZK circuit** is acknowledged in [main.tex §4.3](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex), not as an F-log entry; the statement is precise if that distinction is kept.
- **Evidence:** 41 deterministic scripts, 41/41 outputs, 17/17 gate, 1,591 registered claims, anchor and OTS (confirmed in Bitcoin at blocks 981106/981112/981114); 7 Lean algebraic theorems in the separate `ilichb/diamond-lean` repository; Halmos is a bounded one-actor PASS; no external audit.
- **What this does not establish:** “formally verified protocol” is too strong (the Lean models are small algebraic models; Halmos is one actor; the circuit R1CS is a candidate, not frozen). “Audited” is false; “mainnet” is false; “Sybil solved” is false; “slashing automated” is false.

## 4. Deliverables

- **T2 cost model:** [zk-economics.md](zk-economics.md) + reproducible [`experiments/zk_vs_inclusion.py`](experiments/zk_vs_inclusion.py) and [output](experiments/zk_vs_inclusion_output.txt).
- **T2b inclusion-admission design:** [inclusion-admission-design.md](inclusion-admission-design.md) — what a keccak-inclusion admission path would change and how to evaluate it.
- **T2c batch verification prototype:** [batch-verification.md](batch-verification.md) + [`experiments/batch-verify/`](experiments/batch-verify/) — K M4d proofs in one call; linear, 136k gas/proof at K=64, still ~9× inclusion.
- **T2d recursion feasibility:** [recursion-feasibility.md](recursion-feasibility.md) — why true one-proof recursion is a new build (Grumpkin cycle gadget/ceremony/audit) and what would have to be measured; untested.
- **T2e privacy prototype:** [privacy-circuit.md](privacy-circuit.md) + [`experiments/privacy-circuit/`](experiments/privacy-circuit/) — norm hidden as witness; +834 constraints (+17.3%); verifies and binds 3 words; breaks the current fee rule `S_f(T)` unless payment is redesigned; no on-chain verifier measured.
- **Option A decision + T2f probe:** [option-a-decision.md](option-a-decision.md) + [`experiments/inclusion-admission/`](experiments/inclusion-admission/) — verification of the strategic reading, corrections, **A selected for prototyping**; `verifyEntry` 15,061 gas; inclusion-admission probe 86,693 cold; 9/9 tests.
- **T2g full flow (v2):** [option-a-full.md](option-a-full.md) + [`experiments/option-a-full/`](experiments/option-a-full/) — one Keccak tree root, stable data-layer leaf (no epoch), epoch digest, manager fork + real vault + surcharge + re-admission + invariants; **139,049 cold / 126,540 warm** (M4d 395,255 / 329,682); 11 unit + 5 invariant tests; not production.
- **P-12 Merkle diff:** [p12-merkle-diff.md](p12-merkle-diff.md) + [`experiments/p12-merkle-diff/`](experiments/p12-merkle-diff/) — path + compact **frontier** verifiers and registries; binds/derives `changedEntries` without ZK/Keccak-in-circuit; compact transition 1/3/10/50 = 208k/242k/390k/1.44M gas; unlisted/51-change/old-root/non-sequencer rejected; 23/23 tests; prototype only.
- **P-21 age prototype:** [p21-age-rule.md](p21-age-rule.md) + [`AgeAwareFrontierRegistry.sol`](experiments/p12-merkle-diff/src/AgeAwareFrontierRegistry.sol) + [`p21-manager`](experiments/p21-manager/) — `lastChangedEpoch` from the diff; unchanged leaf ineligible after `A`; only a real change refreshes; age transitions 1/10/50 = 233k/588k/2.40M gas; manager/vault admission gate (142,874 gas, 3/3 tests); limits: changing to another false value refreshes, admitted not ejected; not production.
- **D-7 spec:** [d7-root-leaf-spec.md](../architecture/d7-root-leaf-spec.md) — proposed stable leaf, address-keyed 512-leaf tree, uniqueness, epoch digest, P-12/P-21 boundary and migration; not adopted.
- **T1 threat model:** [identity-sybil.md](identity-sybil.md).
- **T3 design/test plan:** [punishment-loop.md](punishment-loop.md).

## 5. What to do next (mapped to the roadmap)

| Research question | Roadmap | Concrete next step |
|---|---|---|
| Identity/Sybil and the first deployment profile | W2 | Write the identity threat model; evaluate a semi-permissioned/institutional L1 as the first realistic environment; separate identity cost from stake cost |
| Is ZK economically justified for admission? | W3 / W4 | Measure end-to-end Groth16 vs Keccak inclusion; define an aggregation/privacy use case and measure it; decide per-entry admission mechanism |
| How does the punishment loop close? | W1 | Attribution, P-12 binding, P-21 age, collusion alert→sanction, challenge/exit ordering; adversarial tests and external audit |
| Does the mechanism preserve Cost of Attack? | W1 / W4 | Cost-of-Attack model with real data; report it as open until quantified; no abstract claim |
| Can the evidence culture survive growth? | W5 | Every new number gets a script and a registry row; F-log records corrections; TRL/roadmap updated at each release |

## 6. Sprint record

- [2026-12-22 overnight sprint](2026-12-22-sprint.md): T2 model, T2b design, T1 threat model, T3 test plan, OTS confirmation and roadmap/TRL integration.

## 7. Non-claims to keep out of the next write-up

- “Sybil resistance is solved” — the protocol assumes an identity layer; it does not provide one.
- “ZK is required/cheaper” — for per-entry admission, the paper itself prices inclusion at ≤6,990/15,072 gas versus 306,253 cold for `verifyThreshold`; the ZK value case is open.
- “Slashing is automated” — v1 has roles, no validator attribution, no age rule for leaves, and the collusion flag is not a sanction.
- “P-12/P-21 are expiry rules” — P-12 is delta binding; P-21 is age/re-attestation.
- “v0.4 is planned for X” — no version number or date is committed; roadmap W1–W5 has exit criteria, not dates.
- “The protocol is formally verified / audited” — Lean external algebraic models, Halmos one actor, no external security audit.

## Sources

[paper](https://github.com/ilichb/diamond-framework/blob/main/docs/paper/main.tex) · [roadmap](../roadmap.md) · [TRL register](../trl/README.md) · [README trust assumptions](https://github.com/ilichb/diamond-framework#trust-assumptions-in-v1) · [F-log](../audit/numerical-verification.md) · [static-analysis triage](../audit/static-analysis-findings.md) · [audit readiness](../audit/audit-readiness.md)
