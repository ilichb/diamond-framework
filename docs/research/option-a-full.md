# T2g — Full Option A flow: manager + vault + surcharge + D-7 root

**Status:** isolated research prototype; **not** production; no contract/tag/DOI/anchor change. Option A remains selected for prototyping, not adopted.
**Last reviewed:** 2026-12-22
**Code:** [`experiments/option-a-full/`](experiments/option-a-full/) — fork of `AVIPValidatorManager` with inclusion verification, one `InclusionRegistry`, real `AVIPStakeVault`, `MockERC20`, `MockFundSink`; the repository's production contracts are untouched.
**Related:** [Option A decision](option-a-decision.md) · [T2b design](inclusion-admission-design.md) · [T2f probe](experiments/inclusion-admission/) · [P-12 diff](p12-merkle-diff.md) · [D-7 spec](../architecture/d7-root-leaf-spec.md) · [roadmap](../roadmap.md)

## 1. Verification of the T2g plan

The sequence (D-7 root → vault/surcharge → invariants) is sound, with four corrections:

| Plan statement | Verdict | Correction / evidence |
|---|---|---|
| Single Keccak tree keyed by address, stable leaf, epoch bound at the root | **Implemented with a critical correction** | The proposed leaf `keccak256(abi.encode(epoch, validator, norm))` **cannot** be used with `changedEntries <= 50`: if the epoch is in every leaf, every leaf changes each epoch and the freshness budget is always 500. The prototype now uses the data layer's existing leaf `keccak256(abi.encodePacked(address, norm))` (no epoch; stable across epochs), an address-keyed tree, and the existing epoch digest `keccak256(abi.encodePacked(uint256 epoch, bytes32 root))` as the epoch wrapper. This still changes the data-layer ordering/vectors and needs a versioned spec; it is not a drop-in. |
| One root serves admission and fraud, eliminating D-7 off-chain bridge | **Verified for admission/fraud; P-12 can avoid ZK** | One `InclusionRegistry.rootOf(epoch)` tree root is read by the manager and by `verifyEntry`; the same root accepts an admission leaf and a fraud-path leaf (same test). The epoch is bound by the digest, not the leaf. **P-12 update:** a Merkle diff proof ([p12-merkle-diff.md](p12-merkle-diff.md)) binds `changedEntries` to the actual delta without a circuit or Keccak-in-circuit; if a future P-12 needs privacy/ZK, the hash/ceremony question returns. |
| `AVIPStakeVault` integration + ejection surcharge `κ = 0.1` | **Verified** | Real vault, real manager logic copied: `EJECTION_SURCHARGE = 1e17`; `requiredStake(v)` stays at the previous admission's record after a slash; the **next** admission prices `requiredStakeFor(norm) + ejectionsOf(v) * κ`. Re-admission at norm 0.6 requires 0.8 WAD (0.7 + 0.1). |
| Invariant `escrowed(actor) >= stakeOf(actor)` | **Verified with the exact precondition** | The repository invariant is `isAdmitted(a) => escrowed(a) >= stakeOf(a)` (`invariant_everyValidatorIsBacked`), not an unconditional inequality; an unadmitted validator can hold withdrawable escrow. The T2g invariant enforces the conditional form plus `stakeOf >= requiredStake`, base + surcharge, and vault solvency in units. |
| Full manager gas will be close to the 104,074 scenario | **Measured higher** | The corrected full-manager fork measures **139,049 cold / 126,540 warm**; the T2 scenario (104,074) held manager overhead constant and is a lower bound. The extra cost comes from proof decode/leaf/domain/epoch-digest/root calls and the vault check. It is still ~2.8× cheaper than M4d cold. |

## 2. Measured full flow

Raw output: [`full_output.txt`](experiments/option-a-full/full_output.txt); table: [`gas_table.csv`](experiments/option-a-full/gas_table.csv). 11 unit tests + 5 invariant/deep-sequence tests pass.

| Metric | Gas | Convention |
|---|---:|---|
| `vault.deposit` (vault only) | 191,060 | 6-decimal token, 700,000 units |
| **Inclusion admission, cold** | **139,049** | full manager fork + real vault + surcharge/custody handshake; first call, proof in memory/ABI blob; external leafFor/root getters |
| **Inclusion admission, warm** | **126,540** | second validator, same transaction; common root/epoch and code warm |
| Re-admission after slash (surcharge) | 78,434 | same validator, after one ejection; storage partly warm |
| M4d admission, cold | 395,255 | delivered manager, measured 2026-10-28 |
| M4d admission, second (warm) | 329,682 | delivered manager, measured 2026-10-28 |
| Cold ratio M4d / inclusion | **2.84×** | 395,255 / 139,049 |
| Warm ratio M4d / inclusion | **2.61×** | 329,682 / 126,540 |

- The **deposit** is separate in both paths (M4d 395,255 is `manager.admit` only); do not add it only to one side. The vault deposit is the same custody operation in both designs.
- T2's 104,074 is a first-order scenario, not a measurement; T2g supersedes it for the full-manager number.
- The inclusion path is **still ~3× cheaper**; the absolute saving is ~262k gas cold. Whether that is economically decisive depends on gas price and, above all, the capital floor; the probe does not claim it removes the entry barrier.

## 3. D-7 design used by the prototype

- **One tree root per epoch**: `InclusionRegistry.rootOf(epoch)`; `latestEpoch` is the admission epoch.
- **Leaf**: `keccak256(abi.encodePacked(address, norm))` — the data layer's existing leaf, **no epoch**, stable across epochs. Putting the epoch in the leaf would change all leaves every epoch and break `changedEntries <= 50` (P-12).
- **Epoch binding**: `epochRootOf(epoch) = keccak256(abi.encodePacked(uint256 epoch, bytes32 treeRoot))`, the data layer's existing epoch digest; the manager recomputes it and rejects a mismatch. The epoch is bound to the root, not to each leaf.
- **Tree fold**: identical to `AVIPRegistry.verifyEntry` (bottom `keccak256(leaf)`, ordered pairs, depth 9); the prototype's `verifyEntry` is a copy and is tested against the same root/leaf/fraud path. The prototype pads 500 entries to 512; the current data layer tree is 500 with odd promotion — pin the production convention before migrating.
- **Admission**: manager reads `latestEpoch`, `treeRoot` and `epochRoot`; recomputes the digest; builds the stable leaf; calls `verifyEntry(treeRoot, leaf, proof)`; then range `[Theta_r, WAD)` and the existing stake/surcharge/custody rules.
- **Fraud path**: the same `rootOf(epoch)` and `verifyEntry` accept a leaf for another entry; `test_sameRootServesAdmissionAndFraud` checks the root slot and comparison with `manager.registry().verifyEntry`.
- **Not implemented:** sequencer access control on `postRoot`, epoch retirement, re-keyed data-layer ingestion, fraud-game state machine, bridge removal, P-12 diff integration, P-21 expiry.

The epoch digest binds the epoch to the tree root: a proof for a leaf whose tree root changed in the next epoch is rejected (tested, validator 2 changed). A **membership proof for an unchanged leaf against an unchanged tree remains valid at the new epoch** — that is the same entry in the same tree, not a replay of a different admission; anti-replay is per `(validator, admitted)` and root freshness is per tree. If a strict per-epoch proof nonce is required, it must be added at the statement/manager level; putting the epoch in every leaf is not compatible with P-12 freshness. `postRoot` has no caller restriction in the research registry.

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
- One Keccak tree root, a stable address/norm leaf and an epoch digest work for admission and a fraud-path check; a changed-tree epoch proof is rejected; replay of the same admission is rejected.
- D-7 leaf/schema changes required by this design are identifiable and testable; P-12 can use a Merkle diff proof (separate prototype) with the stable leaf.

**Does not establish:**
- Production readiness or audit; `postRoot` access control, root lifecycle, data-layer ingestion, fraud proofs and P-12/P-21 are not implemented.
- That P-12 needs a ZK circuit or Keccak-in-circuit; the diff prototype avoids it for count binding; a future privacy/ZK statement would reopen the hash/ceremony decision.
- That admission gas is the binding barrier to entry (capital floor likely dominates).
- That the invariant profile covers all custody/token/fraud edge cases; it is a focused profile.
- Any change to v0.3.1's claims, contracts, tag, DOI or anchor.

## 6. Recommendation / next steps

1. **Freeze a versioned D-7 leaf/root spec** — drafted in [d7-root-leaf-spec.md](../architecture/d7-root-leaf-spec.md): stable leaf, address-keyed order, uniqueness, 512 zero-padding, epoch digest, access control, fraud path, migration; open decisions listed there. Then update ingestion + `commitment.rs`/vectors + fraud proofs.
2. **P-12:** Merkle diff verifier + path/compact (`frontier`) registries are prototyped and measured ([p12-merkle-diff.md](p12-merkle-diff.md)); transition 50 changes is 1.44M gas with the frontier. Next: re-measure on a real tx including calldata, decide whether count binding is enough or a private/ZK statement is needed; P-21 remains separate.
3. **Productionize the inclusion manager path** (access control, epoch retirement, data-layer integration) and run the existing M8/M9c vault tests plus a full invariant profile on the real manager fork; then external audit.
4. **Keep A as the selected prototype**; recursion (T2d) and privacy (T2e) remain paused for admission.

## 7. Reproduction

```bash
cd docs/research/experiments/option-a-full
forge test -vv                      # 11 unit tests + 5 invariant/deep-sequence tests (T2g v2)
```
