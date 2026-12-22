# D-7 — Root, leaf and epoch-digest specification (proposal, v1)

**Status:** proposed interface for the Option A inclusion path and P-12; **not adopted, not deployed, not audited**. No production contract, tag, DOI or anchor changes.
**Date:** 2026-12-22
**Related:** [T2g full flow](../research/option-a-full.md) · [P-12 Merkle diff](../research/p12-merkle-diff.md) · [P-12 memo](p12-freshness-binding.md) · [T2b design](../research/inclusion-admission-design.md) · [parameters](parameters.md)

## 1. Problem and goal

Today `AVIPRegistry` stores **two** roots per epoch: the keccak `root` used by `verifyEntry`/fraud proofs, and the Poseidon `statementRoot` used by M4d admission (P-16). M4d's Poseidon tree is keyed by validator and zero-padded to `2^9`; the data layer's keccak tree is keyed by tensor position with odd promotion. The off-chain bridge ties them, and the position→address map is the open **D-7**.

Goal of this spec: **one keccak tree, addressed by validator, one root per epoch**, stable leaves across epochs, with the epoch bound by a digest, usable by admission, fraud and a P-12 diff proof. This removes the admission/fraud split and the off-chain bridge for admission. It does **not** solve P-21 (leaf age), attribution, identity/Sybil or the economics.

## 2. Frozen elements of v1

### 2.1 Leaf (stable across epochs)

```text
leaf(v, r) = keccak256(abi.encodePacked(address v, uint256 r))
```

- `v`: 20-byte validator address; `r`: norm in WAD (`uint256`).
- This is the **current data layer leaf** (`Entry::payload` + `Entry::leaf` in `src/datalayer/src/commitment.rs`), so it is the least-change option.
- **No epoch in the leaf.** If the epoch were inside the leaf, every leaf would change every epoch; `changedEntries` would always be 500 and `γN = 50` would be meaningless. This was a T2g draft error, corrected in v2.
- **One address, one leaf.** The address is the key; duplicate validator addresses in an epoch are rejected at ingestion/validation. The current data layer allows duplicates (P-38), so this is a **required behavior change**, not an assumption to leave implicit. A composite key `(address, position)` would reintroduce the D-7 map and is not v1.
- Optional future domain tag (`keccak256(abi.encodePacked(DOMAIN, v, r))`) would change leaf hashes/vectors; not in v1.

### 2.2 Tree shape and ordering

- **512 leaves, depth 9:** the 500 real entries sorted by validator address ascending, then 12 zero leaves. This matches M4d's `2^9` zero-padded shape and gives fixed-depth proofs for admission and P-12.
- **Bottom node:** `keccak256(abi.encodePacked(leaf))`; **pair:** `keccak256(abi.encodePacked(min, max))` — the `AVIPRegistry.verifyEntry` fold (R5-1/R5-2).
- **Migration note:** the current keccak tree is 500 entries with odd promotion and tensor-position order; adopting v1 changes the root, the vectors (`keccak256_vectors.txt`, `merkle_fixture`), and the ordering. This must be a versioned data-layer change, not an in-place reinterpretation.

### 2.3 Epoch root and digest

```text
treeRoot(e)  = root of the 512-leaf tree at epoch e
epochDigest(e) = keccak256(abi.encodePacked(uint256 e, bytes32 treeRoot(e)))
```

- `epochDigest` is the data layer's existing `Epoch::digest` formula; the registry stores `rootOf[e] = treeRoot(e)` and `epochRootOf[e] = epochDigest(e)`.
- Admission reads `latestEpoch`, `treeRoot` and `epochRoot`, recomputes `keccak256(abi.encodePacked(epoch, treeRoot))` and rejects a mismatch. This binds the epoch without touching the leaf.
- **Replay semantics:** a proof for an unchanged leaf against the same tree remains valid at the new epoch (same entry, same tree). If the tree changes, the old path fails. Anti-replay is per `(validator, admitted)` and root freshness is per tree; a strict per-epoch proof nonce would belong in the statement/manager, not in the leaf.
- No Poseidon `statementRoot` in this admission path. M4d is retired or kept only as a legacy/explicitly separate statement; the two slots are not silently merged.

### 2.4 Admission and fraud use the same root

- **Admission:** `verifyEntry(treeRoot(e), leaf(v, r), path)` + `Theta_r <= r < WAD` + stake/surcharge/custody rules. Manager reads the current epoch and root itself; no proof slot is consumed.
- **Fraud/P-12:** the same `treeRoot(e)`/leaf/path; no second root or bridge. P-12 uses the Merkle diff proof over `treeRoot(e-1)` and `treeRoot(e)` (see [p12-merkle-diff.md](../research/p12-merkle-diff.md)).
- **P-21:** not provided by this spec. Age/re-attestation is a separate rule; the leaf can remain unchanged under it. A prototype age rule exists ([p21-age-rule.md](../research/p21-age-rule.md)): `lastChangedEpoch` updated by the diff, admission eligibility `age <= maxAge`, refresh only by a real change. It is admission eligibility only, and P-21 remains open.

## 3. Epoch lifecycle and access control

| Step | Rule (proposed) |
|---|---|
| Genesis (epoch 0) | `sequencer` posts the first root; `changedEntries` is the fixed 500, not a caller argument |
| Transition (e → e+1) | `sequencer` submits a Merkle diff against `rootOf[e]`; the registry **derives** `changedEntries = proof.indices.length`, requires `<= 50`, verifies both roots and the boundary rule, stores root/digest/count, advances `latestEpoch` |
| Roots history | `rootOf[e]`/`epochRootOf[e]`/`changedEntriesOf[e]` retained; old root is available for the next transition and for challenges |
| Roles | sequencer is the only writer; guardian proposes sequencer/verifier rotation with `CHANGE_DELAY = 2 days` (existing M9a); no new EOA |
| Replay | old root is the anchor for the transition; a proof against the wrong epoch root fails; `latestEpoch` advances only on a verified diff |
| Freshness | `changedEntries <= 50` is checked on the **derived** count; genesis is 500 |
| Missing | epoch retirement/pruning, challenge game, data-layer ingestion, on-chain fraud proofs, P-21 — all open |

## 4. P-12 fit

With stable leaves, the P-12 diff binds the **actual** delta to the roots: the verifier reconstructs both roots and requires every unchanged boundary sibling to be equal. This is what `AVIPRegistry.postCommitment` cannot do today (it checks only a declared count). The integrated research registries measure transition gas 181,791 / 355,520 / 1,039,905 / 5,789,294 (path proof) and 208,047 / 241,563 / 389,819 / 1,437,160 (compact frontier proof) for 1/3/10/50 changes (prototype, `viaIR`, calldata excluded). The frontier is preferred for larger deltas; the 50-change case still needs real-tx measurement and an audit. No ZK circuit or Keccak-in-circuit is required for count binding; a future **private** transition would reopen that decision.

## 5. What changes from today (migration surface)

1. **Ingestion:** sort by validator address, reject duplicate addresses, pad to 512, build the tree; produce leaves/paths for admission/fraud/P-12.
2. **Data layer:** `commitment.rs` root/`merkle_root`/`Epoch::digest` (the digest formula stays; tree ordering/padding changes), `merkle_fixture`, `keccak256_vectors.txt`, `bridge.rs` (retire the Poseidon↔keccak bridge for admission), tests.
3. **Registry:** one tree root + epoch digest + derived count; `verifyEntry` stays; `verifyThreshold`/Poseidon slot retired or isolated; `postCommitment` replaced/augmented by transition + diff.
4. **Manager:** reads the tree root/epoch digest and builds the stable leaf; domain `[Theta_r, WAD)` stays; stake/surcharge/custody unchanged.
5. **M4d:** remove from admission; R1CS/circuit evidence, fixture, gas and paper claims would be re-scoped (not deleted); the circuit might remain for a non-admission statement only.
6. **Evidence:** new vectors, tests, gas, claim/F-log/paper updates and re-anchor after adoption; no such change yet.

## 6. Open decisions (explicit)

- **Uniqueness:** v1 requires one leaf per address; how is a duplicate at ingestion handled (reject epoch, last-write-wins, or composite key)? The current data layer allows duplicates (P-38).
- **Padding/order:** 512 zero-padded + address order (v1 proposal) vs 500 odd promotion + address order; v1 requires re-rooting/vectors either way.
- **Leaf domain tag:** keep the current leaf formula (least change) or add a version/domain tag (stronger separation, new vectors).
- **M4d retirement:** fully retire vs keep as a separate statement; the paper's circuit section and 41-script evidence would need a successor statement on adoption.
- **P-12 proof compaction and calldata:** two paths per changed leaf is too large at 50; a frontier/multi-proof and real-tx measurement are required.
- **P-21:** separate age/re-attestation rule; not solved here.
- **Access control:** sequencer/guardian model, epoch retirement, challenge/exit ordering; roles are prototype-level only.
- **Audit:** external security review before any production claim; current spec and prototypes are not audited.

## 7. Non-claims

- This is a **proposal**, not an implemented protocol change; production still uses the two-root M4d path.
- It does not claim the single-tree version removes all trust (sequencer, ingestion, identity/Sybil, roles remain).
- It does not solve P-21, attribution, collusion sanctions, Cost of Attack or the identity assumption.
- It does not claim the P-12 proof is production-ready: the 50-change case is 5.79M gas in the prototype and calldata is excluded.
- It does not claim Keccak is the right hash for a future private ZK statement; that decision returns if privacy is required.
