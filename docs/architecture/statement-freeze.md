# Statement freeze — M4d (candidate)

**Status:** candidate, **not frozen**. The grant's `T1-M2` says the circuit is not
frozen until `P-12`, `P-18`, `P-17` and `B-4` close (`team1-reserved-work.md:90`).
This file pins what the code does today; it does not declare the freeze.

## What the circuit fixes

| Field | Value |
|---|---|
| Circuit | M4d (per-validator admission) |
| Public inputs | `[statementRoot, epoch, uint256(uint160(validator)), certifiedNorm]` |
| Public inputs count | 4 (`ic = 5`, including the constant) |
| Poseidon tree | depth 9, 512 leaves (500 real + 12 zero-padded) |
| Constraints | 4,827 |
| `MAX_NORM` on-chain | `AVIPRegistry.MAX_NORM = 2^64 = 18,446,744,073,709,551,616`; `certifiedNorm >= MAX_NORM` reverts |
| `MAX_NORM` WAD library | `src/reputation/src/wad.rs = 2^127 - 1`; internal, **not** the statement bound |
| `src/zk` circuit last change | `eedf3a1169307b1b8ec6e846316af91ecaffa9a5` (2026-10-28) |
| Tree measured on | R6 `19065ed`; `git diff eedf3a1..HEAD -- src/zk` is empty |

The on-chain bound and the WAD library bound are different objects. The statement
uses the contract bound; the library constant is an internal WAD guard.

## Candidate R1CS

There is no `.r1cs` committed. `src/zk/src/r1cs_hash.rs` synthesizes the same
fixture the admission key uses, calls `finalize()`, and SHA-256s a canonical
encoding: instance/witness/constraint counts, every predicate's matrices, every
row length, every coefficient's canonical field encoding and every variable
index. The result is deterministic:

```text
circuit=m4d
r1cs_sha256=32361ab5854d456efa1a9b8bda7792ccc3a86bc8968185d1a86b8eeee27eccd2
constraints=4827
instance_variables=5
witness_variables=3892
non_zero_coefficients=74930
statement=[statementRoot,epoch,validator,certifiedNorm]
public_inputs=4
max_norm_contract=18446744073709551616
fixture_index=4
fixture_epoch=0
src_zk_circuit_commit=93b18391e984922e1ca72ba605cb1a932614cfd4
```

Reproduce:

```bash
bash src/zk/scripts/r1cs_hash.sh
```

The output is pinned in `src/zk/scripts/r1cs_hash_output.txt`.

## What makes it final

1. `T1-M2` closes: the `P-12` option is chosen in writing, `P-18`/`P-17` are
   closed or explicitly deferred against it, and `B-4` is resolved.
2. The owner records the decision to freeze M4d; then the ceremony (`G3`) installs
   a verifier for exactly this R1CS.
3. Any later change to `src/zk` invalidates this hash and requires a new one.

The `P-12` memo says the statement does not change under any of its options; this
hash freezes the **whole circuit**, which is broader than the statement. That is
why it is a candidate until `T1-M2` closes.
