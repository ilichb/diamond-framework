# P-12 — binding `changedEntries` with a Merkle diff proof (no ZK)

**Status:** isolated research prototype; **not** integrated, not audited, no protocol change. It is an alternative to a ZK epoch-transition circuit for the **binding** part of P-12; P-21 (leaf age) is separate and untouched.
**Last reviewed:** 2026-12-22
**Code:** [`experiments/p12-merkle-diff/`](experiments/p12-merkle-diff/) — `MerkleDiffVerifier.sol` (paths), `MerkleDiffFrontier.sol` (compact), `EpochDiffRegistry.sol`, `EpochFrontierRegistry.sol`, tests `P12Diff.t.sol`, `P12Frontier.t.sol`, `EpochDiffRegistry.t.sol`, `EpochFrontierRegistry.t.sol`; raw output [`output.txt`](experiments/p12-merkle-diff/output.txt), table [`gas_table.csv`](experiments/p12-merkle-diff/gas_table.csv).
**Spec:** [D-7 root/leaf/epoch spec](../architecture/d7-root-leaf-spec.md).
**Related:** [P-12 memo](../architecture/p12-freshness-binding.md) · [T3 punishment loop](punishment-loop.md) · [T2g full flow](option-a-full.md) · [D-7 leaf/epoch design](option-a-full.md#3-d-7-design-used-by-the-prototype)

## 1. What P-12 actually asks

`AVIPRegistry.postCommitment` stores the sequencer's **declared** `changedEntries`; it enforces the freshness budget (`500` at genesis, `<= 50` afterwards) and nothing binds that count to the difference between the two committed roots. The current tree hides the delta; the contract cannot tell whether 50 or 500 leaves changed. That is P-12.

The P-12 memo already notes the bound can be closed without changing the circuit statement. T3 listed a “committed changed set” and “incremental Merkle” option; this prototype implements a **Merkle diff proof** for the tree roots the protocol already commits. It needs no circuit, no trusted setup and no Keccak-in-circuit.

## 2. Important prerequisite: leaf stability (and the T2g correction)

A Merkle diff only makes sense if **unchanged entries keep the same leaf hash across epochs**. The data layer already does this: leaf `keccak256(abi.encodePacked(address, uint256))` has no epoch; the epoch is bound by the epoch digest `keccak256(abi.encodePacked(uint256 epoch, bytes32 root))`. In T2g the first draft put `epoch` inside the leaf; that makes **every leaf change every epoch**, so `changedEntries` would always be 500 and the `<= 50` rule would be meaningless. T2g was corrected: stable leaf, address-keyed tree, epoch bound by the digest/wrapper. This is a hard constraint on the D-7 schema.

## 3. Proof shape and soundness sketch

Given `oldRoot`, `newRoot`, changed indices `i_0 < … < i_{n−1}`, old/new leaves for each, and old/new sibling paths (depth 9; flat arrays), the verifier:

1. Reconstructs `oldRoot` and `newRoot` from the old/new leaves and paths.
2. For each changed index and each level, computes its sibling node at that level. If that sibling subtree contains **no** changed index (checked by binary search over the sorted indices, shifted by the level), requires `oldSibling == newSibling`.
3. Requires `n == declaredChanged`, `n <= 50`, indices in `[0, 500)`, strictly increasing, old leaf ≠ new leaf, and paths of length 9. With `n = 0`, requires `oldRoot == newRoot`.

**Why it binds the delta:** suppose an unlisted leaf changed. Take the lowest common ancestor of that leaf and any listed changed leaf; the child subtree containing the unlisted change is a sibling on a listed path and contains no listed changed index (by choice of LCA), so its old and new hashes would differ and the boundary check fails. If there is no listed changed leaf, `oldRoot == newRoot` is required. Thus every difference between the roots is attributable to a listed leaf.

**What it reveals:** old and new leaves and sibling paths of the changed entries. The tensor is public in the current data layer, so this reveals nothing the data layer does not already publish; it does **not** provide privacy. A future private statement would need ZK or a hiding commitment.

## 4. Measured prototypes

`Foundry 1.5.1`, Solc 0.8.33, `viaIR`, `optimizer=false`; 512-leaf tree (500 entries + 12 padding, depth 9), leaf `keccak256(abi.encodePacked(address, norm))`, same fold as `AVIPRegistry.verifyEntry`. The project has **27 tests**: 23 for P-12 (12 path/registry + 11 frontier/compact registry) and 4 for the P-21 age prototype ([p21-age-rule.md](p21-age-rule.md)).

| Changed entries | `verifyDiff` gas | Note |
|---:|---:|---|
| 1 | 85,161 | one changed leaf |
| 3 | 260,825 | |
| 10 | 930,559 | |
| 50 | **5,611,666** | worst case within `γN=50` |

### 4.1 Compact frontier proof

`MerkleDiffFrontier.sol` sends changed leaves + **only the frontier siblings** (nodes not ancestor of a changed leaf), consumed in deterministic level order; it reconstructs both roots bottom-up. It removes the two full paths per changed leaf (900 words at 50 changes → 6 frontier words).

| Changed entries | `verifyDiff` paths | `verifyDiff` frontier | Frontier words |
|---:|---:|---:|---:|
| 1 | 85,161 | 113,535 | 9 |
| 3 | 260,825 | 142,878 | 8 |
| 10 | 930,559 | 294,194 | 7 |
| 50 | **5,611,666** | **1,343,242** | 6 |

The frontier is slightly more expensive for 1–3 changes (fixed overhead) and **4.2× cheaper at 50**. Both variants reject unlisted changes and wrong declared counts; the frontier also enforces boundary length and root match and uses the bottom-node hash `keccak256(leaf)` at level 0.

- The proof is **per epoch**, not per admission; compare with per-admission inclusion (~15k) and M4d (~395k) only as scale, not as the same quantity.
- Even 1.34M for 50 changes is a prototype figure: `viaIR`, `optimizer=false`, and no tx calldata (the frontier is 6 words at 50, much smaller than paths, but changed leaves/indices still add calldata). Production should compile without `viaIR`, measure on a real tx, and test alternative tree layouts.
- The test tree is padded to 512; the current data layer tree is 500 entries with odd promotion. The diff algorithm is independent of the padding/odd rule, but the production spec must pin the exact tree and vectors; gas will differ.
- Foundry internal-call gas excludes the transaction calldata cost of the proof; on a real transaction the proof size (roughly `2 × 9 × 32 B` per changed leaf plus leaves/indices) adds calldata gas. For 50 changes that is material and should be measured on a real transaction.

## 5. Integrated epoch transition (prototype)

[`EpochDiffRegistry.sol`](experiments/p12-merkle-diff/src/EpochDiffRegistry.sol) integrates the diff into an epoch registry:

- `postGenesis(root)` — sequencer only, once; epoch 0, `changedEntries = 500` fixed.
- `transition(DiffProof)` — sequencer only; requires `oldRoot == rootOf[latestEpoch]`; verifies the diff against the previous root; **derives** `changedEntries = indices.length` (no declared count); enforces `<= 50`; stores `rootOf`, `epochRootOf`, `changedEntriesOf`; advances the epoch; emits.
- Tests (`EpochDiffRegistryTest`, 6/6): accepts 3 changes and derives count; rejects unlisted change; rejects 51 changes; rejects wrong old root and non-sequencer caller; accepts a zero-change transition (`oldRoot == newRoot`, count 0); gas scaling.

| Transition changes | Gas (registry + verifier; `viaIR`; calldata excluded) |
|---:|---:|
| 1 | 181,791 |
| 3 | 355,520 |
| 10 | 1,039,905 |
| 50 | **5,789,294** |

The registry adds ~95k–178k gas over `verifyDiff` (access control, old-root/digest checks, storage writes and events; the 50-change delta is larger); the count is derived from the proof, not from a caller field. `test_rejectsUnlistedChange` and `test_rejects51Changes` are the P-12 negative cases.

## 6. Limits

- **Not production-integrated:** `AVIPRegistry.postCommitment` does not accept/verify diff proofs yet; this is an isolated registry. Old roots are retained in the prototype; epoch retirement, challenge game, data-layer ingestion and the migration in the [D-7 spec](../architecture/d7-root-leaf-spec.md) are not implemented. Genesis is handled without a diff.
- **P-21 prototype separate:** an age rule is prototyped in [p21-age-rule.md](p21-age-rule.md) (unchanged leaf ages out; only a real change refreshes); it is admission eligibility only, changing to another false value still refreshes, and admitted validators are not ejected. P-21 remains open.
- **No attribution/collusion:** P-12 is count binding only; T3's attribution, alert→sanction and exit ordering remain open.
- **No privacy:** changed leaves and paths are revealed.
- **No claim about ZK:** this does not say a ZK epoch proof is never useful; it says the binding can be done without one. If a private/hidden transition is required, the ZK hash/ceremony question returns.

## 7. Recommendation

1. **P-12 integration is prototyped** (`EpochDiffRegistry` path and `EpochFrontierRegistry` compact): count derived, old root enforced, access control, unlisted/51-change rejection. Next: integrate into a production-shaped registry path only after the [D-7 spec](../architecture/d7-root-leaf-spec.md) is frozen.
2. **Compact proof is prototyped** (frontier): 50 changes drop from 5.79M to 1.44M transition gas; still measure on a real transaction including calldata and compile without `viaIR`. The 1-change frontier is slightly slower than paths; choose per batch size.
3. **Freeze D-7** with the tree/leaf/epoch spec and pinned vectors: stable leaf, address-keyed order, uniqueness, 512 zero-padding vs 500 odd promotion, epoch digest.
4. **Decide P-12/P-21 separately:** P-12 count binding can be Merkle-diff (no ZK); P-21 age still needs its own rule; if a future statement needs privacy, revisit ZK/ceremony explicitly.
5. **Do not claim P-12 closed** until production integration, tests, audit and paper/F-log update exist.

## 8. Reproduction

```bash
cd docs/research/experiments/p12-merkle-diff
forge test -vv
```
