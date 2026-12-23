# T3 — Closing the punishment loop: design and test plan

**Status:** design/test plan; no contract change; no new paper claim.
**Last reviewed:** 2026-12-22
**Related:** [research agenda T3](README.md#t3--closing-the-punishment-loop) · [roadmap W1](../roadmap.md#w1--data-layer-binding-age-and-attribution-paper-7-10-p-12-p-21) · [p12 memo](../architecture/p12-freshness-binding.md) · [paper §7/§10](../paper/main.tex)

## 1. What exists and what does not

| Link | Current state | Evidence |
|---|---|---|
| Reputation ingestion | Off-chain `f_c` in Rust; `Window` is three counts with no timestamp/finality; finality/window assignment is the ingestion's responsibility | [main.tex §7.1](../paper/main.tex); `src/datalayer/src/ingestion.rs` |
| Admission | M4d proves a Poseidon leaf `(validator, T(i))` in the epoch root; the manager checks `certifiedNorm >= Theta_r` | [main.tex §4](../paper/main.tex) |
| Freshness | `changedEntries` is declared by the sequencer; the registry compares it with `γN = 50` (500 at genesis) but cannot verify the delta; P-12. An unchanged leaf never expires; P-21 | [main.tex §7.2/§7.6](../paper/main.tex) |
| Report / adjudication | Data layer adjudicates and reports; the manager acts; in v1 the publisher is the sequencer, not the validator; validator attribution is not implemented | [main.tex §7.4/§10.2](../paper/main.tex) |
| Slash | `slashAuthority` authorises `slash`; in Fuji it is a 2-of-3 Safe with two local test keys and an undocumented third owner; no on-chain court | [README trust assumptions](../../README.md#trust-assumptions-in-v1); [audit readiness](../audit/audit-readiness.md) |
| Collusion alert | `AVIPCollusionAlertChannel` records a flag, no revocation path, no deployed consumer; the detector is not connected to reputation/sanctions; graph map D-7 open; heavy-tail FPR 1.0 (F-019–F-021) | [main.tex §10.2](../paper/main.tex); [F-log](../audit/numerical-verification.md) |
| Exit / challenge window | No exit path in the manager; no unbonding delay; the detection window is a declared model constraint, not enforced | [main.tex §10.2](../paper/main.tex) |

**Two different gaps, not one:** P-12 is the **binding of the declared change count to the committed roots**; P-21 is the **age/re-attestation of an unchanged leaf**. “Adding an expiry rule” addresses only P-21. “Binding the delta” addresses P-12. A design that says “P-12/P-21 expiry” is wrong.

## 2. Target outcome

A report → attribution → effective sanction path that can be tested end to end, without adding a new centralisation hole. Concretely:

1. **Attribution:** a fraudulent leaf is attributed to the validator that controls it (not only to the sequencer that posted the root), with a defined evidence object and challenge procedure.
2. **P-12:** the declared change count is bound to the committed roots (or the changed set is committed), so the freshness budget is checkable rather than declared.
3. **P-21:** an unchanged fraudulent leaf can be aged out or re-attested, with a rule that cannot be bypassed by simply not touching it.
4. **Collusion:** an alert is connected to a sanction only after its false-positive rate is measured on the deployed graph family and a dispute window exists.
5. **Roles:** the path does not rely on an unaccountable EOA; `slashAuthority`, `sequencer`, `guardian` and `notifier` remain explicit and minimal; production keys/Safe composition are defined.
6. **Ordering:** an exit/unbonding delay and a challenge window are sequenced against the adjudication so deterrence is not read assuming an escrow that could leave.

These are **design goals**, not claims that the current contracts already do this.

## 3. Options to evaluate (no new protocol chosen here)

### 3.1 P-12 — binding the delta

| Option | Idea | Cost / risk | Notes |
|---|---|---|---|
| Commit changed set | Sequencer commits a hash/list of `(validator, old, new)` changes; verifier checks count and consistency with roots | Calldata; needs a proof that the set matches both roots | The p12 memo prices ~4.2 KB/epoch for 50 triples (~67k gas at 16 gas/nonzero byte, arithmetic not measured) |
| Incremental Merkle/append-only | Make the changed entries provable from the two roots | Contract/state redesign; proof size; requires a root convention | Must preserve the two-root separation (keccak vs Poseidon) and D-7 |
| **Merkle diff proof (prototype)** | Reveal changed leaves + old/new paths; require unchanged boundary siblings equal; bind `changedEntries` to the actual delta without ZK | Per-epoch proof; calldata grows with changes; reveals changed leaves (tensor is public); no circuit/ceremony | **Measured prototype** [`p12-merkle-diff.md`](p12-merkle-diff.md): 1/3/10/50 changes = 85k/261k/931k/5.61M gas (`viaIR`, prototype); unlisted change rejected; not integrated/audited |
| ZK delta proof | Prove the delta relation in-circuit | New circuit + ceremony; proves a statement over public tensor? | Does not solve the data-availability/ingestion problem by itself; only needed if the transition must be private |
| Bounded verifier committee + bond | A bonded committee attests the delta; challenge if wrong | New trust assumption and bond; could be a stepping stone | Must be explicit; not “on-chain guarantee” |

### 3.2 P-21 — age/re-attestation

| Option | Idea | Cost / risk |
|---|---|---|
| **Epoch age bound (prototype)** | Leaf older than `A` epochs without a real change is not admission-eligible; age from `lastChangedEpoch` updated by P-12 diff; manager/vault admission gate | `A` is a deployment parameter; legitimate inactive validators lose eligibility; already admitted not ejected; changing to another false value refreshes | **Measured** [`p21-age-rule.md`](p21-age-rule.md): age 1/10/50 transitions = 233k/588k/2.40M gas; manager gate 142,874 gas; boundary/zero-change/manager tests; prototype only |
| Re-attestation | Validator re-publishes the leaf periodically; stale leaves expire | Liveness burden; collusion could keep a fraud leaf alive; needs a window. **Free same-leaf refresh would bypass P-21**; not implemented; if used, needs bond/challenge |
| Challenge period + unbonding | A challenge window after admission before withdrawal; keep escrow available | Needs an exit path; not in v1 |
| Sliding-window re-derivation | Recompute historical entries with a lag; stale entries not re-certified | Data/ingestion work; does not by itself attribute fraud |

### 3.3 Attribution and collusion

- **Attribution:** bind the leaf to the validator (M4d already publishes the validator address and `T(i)`), but the publisher is the sequencer; a report needs a proof that the sequencer's leaf matches the validator's admitted state. Options: validator-signed submission, a data-layer attestation with challenge, or a direct on-chain proof. Each adds a role or a proof; compare trust assumptions.
- **Collusion alert:** do not wire the current spectral detector directly to slashing. Calibrate on the deployed graph family, estimate false positives (ER vs Chung–Lu; F-019–F-021), and use a **dispute window** before weight/stake is reduced. The on-chain flag currently has no consumer; adding one is a sanction design, not just code.
- **D-7:** the map from tensor `T` to collaboration graph `W` is open; a collusion sanction cannot be evaluated on a graph that the protocol does not define.

## 4. Test plan (adversarial, before any contract change)

1. **P-12 diff tests (new):** [`p12-merkle-diff.md`](p12-merkle-diff.md): changed count exact; unlisted change rejected; zero-change requires equal roots; 0/1/10/50 changes; tree/leaf/epoch vectors pinned. The prototype is isolated; integration into `postCommitment` is pending.
2. **Attribution tests:** can a valid validator be slashed for a sequencer-published leaf? Can a sequencer pin a slash on an unrelated validator? Can a validator evade attribution by rotating keys or using a relay? Use the real registry/manager/vault handshake, not mocks.
3. **Delta tests:** a declared `changedEntries = 0` with a different root must be rejected (P-12). A changed set that exceeds `γN` must be rejected; a set that is within budget must be accepted. Test the genesis 500 rule.
3. **Age tests:** an unchanged fraudulent leaf must eventually fail admission or trigger re-attestation (P-21). Test the boundary (`A−1`, `A`, `A+1` epochs), zero-change epochs, change-to-another-false-value, and a legitimate inactive validator. Prototype: [`p21-age-rule.md`](p21-age-rule.md).
4. **Alert tests:** a false-positive graph must not slash; a true positive must produce a sanction only after the dispute window; the alert must be revocable or expire; test the heavy-tail case explicitly.
5. **Ordering tests:** a withdrawal attempted during the challenge window must not reduce the escrow below the slashable amount; a challenge after exit must be impossible or bounded.
6. **Role tests:** `slashAuthority`, `guardian`, `sequencer`, `notifier` cannot self-approve; rotation delays hold; no EOA in the production path; a compromised role is bounded and detectable.
7. **Invariants:** conservation of escrow; `isBacked`; one slash per fraud; no double-slash across chains; no alert-to-slash without attribution.

## 5. Exit criteria (W1)

- Written, reviewed design for P-12 and P-21 with explicit trust assumptions and cost estimates.
- A valid path from report to validator attribution to a slash that can be executed and challenged, with tests on the real contracts (or a documented, audited replacement).
- Collusion alert→sanction only with a measured false-positive rate on the deployed graph family and a dispute window.
- No new EOA/unaccountable role; all roles and delays documented; external audit before any production claim.
- Paper/F-log update and a new anchor after any contract/rule change.

## 6. Non-claims

- “P-12 and P-21 are expiry rules” — P-12 is delta binding; P-21 is age/re-attestation.
- “Slashing is automated” — v1 has roles, no validator attribution, no age rule, no alert consumer.
- “v0.4 will ship this” — no version/date is committed; the roadmap W1/W3 owns the work.
- “The collusion flag is a sanction” — no deployed contract consumes it; it is an alert flag.
