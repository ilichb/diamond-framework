# T2g — Full Option A flow: manager + vault + surcharge + D-7 root

**Status:** isolated research prototype; **not** production; no contract/tag/DOI/anchor change. Option A remains selected for prototyping, not adopted.
**Last reviewed:** 2026-12-22
**Code:** [`experiments/option-a-full/`](experiments/option-a-full/) — fork of `AVIPValidatorManager` with inclusion verification, one `InclusionRegistry`, real `AVIPStakeVault`, `MockERC20`, `MockFundSink`; the repository's production contracts are untouched.
**Related:** [Option A decision](option-a-decision.md) · [T2b design](inclusion-admission-design.md) · [T2f probe](experiments/inclusion-admission/) · [W1 P-12](../architecture/p12-freshness-binding.md) · [roadmap](../roadmap.md)

## 1. Verification of the T2g plan

The sequence (D-7 root → vault/surcharge → invariants) is sound, with four corrections:

| Plan statement | Verdict | Correction / evidence |
|---|---|---|
| Single Keccak tree keyed by address, leaf `keccak256(abi.encode(epoch, validator, norm))` | **Implemented, but not a drop-in** | Current data layer leaf is `keccak256(abi.encodePacked(address, uint256))` with the epoch only in the per-epoch root slot (`src/datalayer/src/commitment.rs`); current `bridge.rs` keys leaves by tensor position. The proposed leaf adds `epoch` and uses `abi.encode`; it changes ingestion, commitment vectors, fraud proofs and tests. A production schema should also carry a **domain/version tag** and pinned vectors. The prototype implements the proposed schema as-is. |
| One root serves admission and fraud, eliminating D-7 off-chain bridge | **Verified for admission/fraud; caveat for P-12** | One `InclusionRegistry.rootOf(epoch)` is read by the manager and by `verifyEntry`; the same root accepts an admission leaf and a fraud-path leaf (same test). **But** `bridge.rs` says a Keccak gadget inside the ZK circuit is infeasible at this size. A future P-12 epoch-transition circuit will likely need a Poseidon/other commitment, so D-7 root unification does **not** settle P-12's hash/ceremony; it removes the admission/fraud split only. Decide P-12's statement before freezing the leaf schema. |
| `AVIPStakeVault` integration + ejection surcharge `κ = 0.1` | **Verified** | Real vault, real manager logic copied: `EJECTION_SURCHARGE = 1e17`; `requiredStake(v)` stays at the previous admission's record after a slash; the **next** admission prices `requiredStakeFor(norm) + ejectionsOf(v) * κ`. Re-admission at norm 0.6 requires 0.8 WAD (0.7 + 0.1). |
| Invariant `escrowed(actor) >= stakeOf(actor)` | **Verified with the exact precondition** | The repository invariant is `isAdmitted(a) => escrowed(a) >= stakeOf(a)` (`invariant_everyValidatorIsBacked`), not an unconditional inequality; an unadmitted validator can hold withdrawable escrow. The T2g invariant enforces the conditional form plus `stakeOf >= requiredStake`, base + surcharge, and vault solvency in units. |
| Full manager gas will be close to the 104,074 scenario | **Measured higher** | The full manager fork measures **133,223 cold / 122,694 warm**; the T2 scenario (104,074) held manager overhead constant and is a lower bound. The +29k comes from proof decode/leaf/domain/root call/verifyEntry externality and the vault check. The measured comparison is still ~3× cheaper than M4d. |

## 2. Measured full flow

Raw output: [`full_output.txt`](experiments/option-a-full/full_output.txt); table: [`gas_table.csv`](experiments/option-a-full/gas_table.csv). 11 unit tests + 5 invariant/deep-sequence tests pass.

| Metric | Gas | Convention |
|---|---:|---|
| `vault.deposit` (vault only) | 191,060 | 6-decimal token, 700,000 units |
| **Inclusion admission, cold** | **133,223** | full manager fork + real vault + surcharge/custody handshake; first call, proof in memory/ABI blob |
| **Inclusion admission, warm** | **122,694** | second validator, same transaction; common root/epoch and code warm |
| Re-admission after slash (surcharge) | 74,608 | same validator, after one ejection; storage partly warm |
| M4d admission, cold | 395,255 | delivered manager, measured 2026-10-28 |
| M4d admission, second (warm) | 329,682 | delivered manager, measured 2026-10-28 |
| Cold ratio M4d / inclusion | **2.97×** | 395,255 / 133,223 |
| Warm ratio M4d / inclusion | **2.69×** | 329,682 / 122,694 |

- The **deposit** is separate in both paths (M4d 395,255 is `manager.admit` only); do not add it only to one side. The vault deposit is the same custody operation in both designs.
- T2's 104,074 is a first-order scenario, not a measurement; T2g supersedes it for the full-manager number.
- The inclusion path is **still ~3× cheaper**; the absolute saving is ~262k gas cold. Whether that is economically decisive depends on gas price and, above all, the capital floor; the probe does not claim it removes the entry barrier.

## 3. D-7 design used by the prototype

- **One root per epoch**: `InclusionRegistry.rootOf(epoch)`; `latestEpoch` is the admission epoch.
- **Leaf**: `keccak256(abi.encode(epoch, validator, norm))`; epoch and validator are inside the leaf.
- **Tree fold**: identical to `AVIPRegistry.verifyEntry` (bottom `keccak256(leaf)`, ordered pairs, depth 9); the prototype's `verifyEntry` is a copy and is tested against the same root/leaf/fraud path.
- **Admission**: manager reads `latestEpoch`, root and builds the leaf; `verifyEntry(root, leaf, proof)`; then range `[Theta_r, WAD)` and the existing stake/surcharge/custody rules.
- **Fraud path**: the same `rootOf(epoch)` and `verifyEntry` accept a leaf for another entry; `test_sameRootServesAdmissionAndFraud` checks the root slot and comparison with `manager.registry().verifyEntry`.
- **Not implemented:** sequencer access control on `postRoot`, epoch retirement, data-layer ingestion producing this leaf, fraud-game state machine, bridge removal, P-12 statement, P-21 expiry.

The epoch inside the leaf plus the per-epoch root rejects a proof from epoch 0 at epoch 1 (tested), a proof for another validator (tested), and a replay of the same admission (tested). The prototype still needs a real access-control/role model and root lifecycle; `postRoot` has no caller restriction in the research registry.

## 4. Invariant profile

`OptionAInvariantsTest` (Foundry invariant runs 32 × depth 24; 768 calls per invariant, 0 reverts; handler calls admit/deposit/slash/withdraw; paths hit) plus a deterministic deep sequence (admit → slash → deposit → re-admit):

| Invariant | Result |
|---|---|
| `isAdmitted(a) => escrowed(a) >= stakeOf(a)` and `vault.isBacked(a)` | PASS |
| `isAdmitted(a) => stakeOf(a) >= requiredStake(a)` | PASS |
| `isAdmitted(a) => requiredStake(a) == requiredStakeFor(norm) + ejectionsOf(a) * κ` | PASS (norm 0.6) |
| `!isAdmitted(a) => stakeOf(a) == 0` | PASS |
| `sum escrowedUnits(actors) <= token.balanceOf(vault)` | PASS |
| Deep sequence admit → slash → re-admit with surcharge | PASS |
| Handler path reachability | admit/deposit/slash/withdraw all exercised |

These are author-run invariants, not an independent audit. The handler uses a fixed norm (0.6) for its actors and a single root; it does not fuzz the data-layer/root lifecycle, custody token quirks, or the fraud game.

## 5. What T2g establishes and what it does not

**Establishes:**
- A full inclusion admission path through a manager fork, real vault, surcharge and re-admission is implementable with the existing custody handshake and stake math.
- Measured cold/warm admission gas, deposit gas, re-admission gas, and 0 invariant failures on the tested profile.
- One Keccak root and a leaf including epoch/validator work for both admission and a fraud-path check, with epoch/validator replay rejected.
- D-7 leaf/schema changes required by this design are identifiable and testable.

**Does not establish:**
- Production readiness or audit; `postRoot` access control, root lifecycle, data-layer ingestion, fraud proofs and P-12/P-21 are not implemented.
- That Keccak is the right hash for future P-12; the bridge note says Keccak in-circuit is infeasible at this size.
- That admission gas is the binding barrier to entry (capital floor likely dominates).
- That the invariant profile covers all custody/token/fraud edge cases; it is a focused profile.
- Any change to v0.3.1's claims, contracts, tag, DOI or anchor.

## 6. Recommendation / next steps

1. **Freeze a versioned D-7 leaf/root spec** (domain tag + `(epoch, validator, norm)`; per-epoch root; access-controlled `postRoot`; fraud path) and update ingestion + `commitment.rs`/vectors + fraud proofs.
2. **Decide P-12's hash/statement before freezing:** if P-12 needs a ZK epoch transition, Keccak's in-circuit cost likely requires a Poseidon/other commitment; either keep a second commitment with a documented binding or change the transition mechanism. Do not claim the single Keccak root removes that decision.
3. **Productionize the inclusion manager path** (access control, epoch retirement, data-layer integration) and run the existing M8/M9c vault tests plus a full invariant profile on the real manager fork; then external audit.
4. **Keep A as the selected prototype**; recursion (T2d) and privacy (T2e) remain paused for admission; epoch-transition ZK (P-12) is a separate W1/W3 decision after the root/leaf spec.

## 7. Reproduction

```bash
cd docs/research/experiments/option-a-full
forge test -vv                      # 11 unit tests + 5 invariant/deep-sequence tests
```
