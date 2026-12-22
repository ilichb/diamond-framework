# P-12 — binding `changedEntries` with a Merkle diff proof (no ZK)

**Status:** isolated research prototype; **not** integrated, not audited, no protocol change. It is an alternative to a ZK epoch-transition circuit for the **binding** part of P-12; P-21 (leaf age) is separate and untouched.
**Last reviewed:** 2026-12-22
**Code:** [`experiments/p12-merkle-diff/`](experiments/p12-merkle-diff/) — `MerkleDiffVerifier.sol`, `P12Diff.t.sol`; raw output [`output.txt`](experiments/p12-merkle-diff/output.txt), table [`gas_table.csv`](experiments/p12-merkle-diff/gas_table.csv).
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

## 4. Measured prototype

`Foundry 1.5.1`, Solc 0.8.33, `viaIR`, `optimizer=false`; 512-leaf tree (500 entries + 12 padding, depth 9), leaf `keccak256(abi.encodePacked(address, norm))`, same fold as `AVIPRegistry.verifyEntry`. Six tests pass: 3 changed entries accepted; unlisted change rejected; declared count mismatch rejected; zero changes; both gas tests.

| Changed entries | `verifyDiff` gas | Note |
|---:|---:|---|
| 1 | 85,161 | one changed leaf |
| 3 | 260,825 | |
| 10 | 930,559 | |
| 50 | **5,611,666** | worst case within `γN=50` |

- The proof is **per epoch**, not per admission; compare with per-admission inclusion (~15k) and M4d (~395k) only as scale, not as the same quantity.
- The 50-change case is expensive for a prototype: two full paths per changed leaf (2 × 9 words) plus `viaIR`/memory overhead. A production proof can be compacted (shared frontier/multi-proof; one path per boundary node) and should compile without `viaIR`; **do not** treat 5.6M as the final cost.
- The test tree is padded to 512; the current data layer tree is 500 entries with odd promotion. The diff algorithm is independent of the padding/odd rule, but the production spec must pin the exact tree and vectors; gas will differ.
- Foundry internal-call gas excludes the transaction calldata cost of the proof; on a real transaction the proof size (roughly `2 × 9 × 32 B` per changed leaf plus leaves/indices) adds calldata gas. For 50 changes that is material and should be measured on a real transaction.

## 5. Limits

- **Not integrated:** `AVIPRegistry.postCommitment` does not accept or verify diff proofs; old roots must be available for the transition; access control/epoch lifecycle/sequencer reveal path are not implemented; genesis (500) is out of scope; the verifier has no access control and is a stateless prototype.
- **Not audited / no formal proof:** the soundness sketch covers the root/boundary rule, but a formal argument and adversarial review are required; a malformed proof should fail closed (the prototype reverts on shape errors and returns false on boundary/root mismatch).
- **P-21 untouched:** an unchanged fraudulent leaf still never expires; this binds the count, not the age.
- **No attribution/collusion:** P-12 is count binding only; T3's attribution, alert→sanction and exit ordering remain open.
- **No privacy:** changed leaves and paths are revealed.
- **No claim about ZK:** this does not say a ZK epoch proof is never useful; it says the binding can be done without one. If a private/hidden transition is required, the ZK hash/ceremony question returns.

## 6. Recommendation

1. **Integrate the diff proof into the registry path** in a research branch: verify `oldRoot → newRoot` and derive `changedEntries` from the proof length, instead of trusting the declared count; store the old root (or read epoch `e−1`); keep the genesis 500 rule; test 0/1/10/50 changes, unlisted changes, old/new root freshness and replay.
2. **Compact the proof** (shared paths/frontier) and re-measure on a real transaction including calldata; the 50-change 5.6M prototype cost is not acceptable as-is.
3. **Pin the tree/leaf/epoch spec with vectors** (stable leaf; epoch digest; address-keyed order; odd promotion vs padding) before freezing D-7; keep the leaf schema versioned.
4. **Decide P-12/P-21 separately:** P-12 count binding can be Merkle-diff (no ZK); P-21 age still needs its own rule; if a future statement needs privacy, revisit ZK/ceremony explicitly.
5. **Do not claim P-12 closed** until the integrated path, tests, audit and paper/F-log update exist.

## 7. Reproduction

```bash
cd docs/research/experiments/p12-merkle-diff
forge test -vv
```
