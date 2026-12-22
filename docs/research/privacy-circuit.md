# T2e — Privacy prototype: threshold admission with a private norm

**Status:** isolated research prototype; **not** in the delivered path; no contract change; no privacy claim for v0.3.1.
**Last reviewed:** 2026-12-22
**Prototype:** [`experiments/privacy-circuit/`](experiments/privacy-circuit/) — overlay + `run.sh` that builds a temporary copy of `src/zk`; the repository's `src/zk` is untouched.
**Related:** [T2 cost model](zk-economics.md) · [T2b inclusion design](inclusion-admission-design.md) · [T2c batch prototype](batch-verification.md) · [roadmap W3](../roadmap.md#w3--production-cryptography-and-external-security-audit)

## 1. What was built

A variant of the M4d admission circuit in which:

- the **public statement is `[root, epoch, validator]`** (3 words instead of 4);
- `norm` is a **private witness**;
- the circuit enforces the admission threshold **in-circuit** (`Theta_r = 0.5 WAD <= norm < 1 WAD`) as well as membership of `Poseidon(validator, norm)` in the epoch root.

The measurement compares the unmodified M4d circuit (`[root, epoch, validator, norm]`) and the norm-private variant on the same fixture (N = 500, admission index 4, epoch 0), with seeded setup/proof and `cargo run --release --offline`.

## 2. Measured result

Raw output: [`experiments/privacy-circuit/output.txt`](experiments/privacy-circuit/output.txt). Times vary by run; constraints and binding are deterministic.

| Metric | M4d (public norm) | Norm-private | Delta |
|---|---:|---:|---:|
| R1CS constraints | 4,827 | **5,661** | **+834 (+17.3%)** |
| Instance variables | 5 | 4 | −1 |
| Witness variables | 3,892 | 4,378 | +486 |
| `ic` length | 5 | 4 | −1 |
| Public words | 4 | **3** | −1 |
| Statement binding | [true,true,true,true] | [true,true,true] | 3/3 bound |
| Verifies | true | true | — |
| Setup time (one run) | ~0.42 s | ~0.44 s | ~+5% |
| Prove time (one run) | ~0.32 s | ~0.32 s | ~0% (noise) |

**Boundary test:** a fixture norm below `Theta_r` (index 0, `0.1173 WAD`) synthesises with `satisfied = false`; the above-threshold norm (index 4, `0.6656 WAD`) satisfies the circuit. The in-circuit threshold check works in both directions on the tested cases.

The +834 constraints are the expected order: removing one public input frees one instance variable, while the in-circuit threshold check (bit decomposition of `norm - Theta_r`) and the private witness allocation add witness variables. The proving/setup times are not materially higher in this single run; they are indicative, not a benchmark profile.

## 3. The economic conflict (why this is not a drop-in)

The delivered payment rule is

```text
S_f(T) = max(S_min, Theta - C_R(T)),   C_R(T) = 0.8 T / (1 + T)
```

The manager currently receives `certifiedNorm` as a public input and uses it to compute the stake and the fee. If `norm` is hidden, the manager **cannot compute `S_f(T)`**. The options are all protocol changes:

1. **Fixed stake** (e.g. `Theta` or `S_min`): loses the reputation-weighted discount that is the point of the mechanism.
2. **Reveal a bucket/range** (a second proof or range proof over `norm`): the manager charges per bucket; the norm is coarsened, not fully hidden, and the fee is a step function.
3. **Commit `S_f` as a public input**: since `C_R` is invertible, revealing the fee reveals `norm`; no privacy against the manager or anyone reading the proof.
4. **Private payment** (commitment to stake plus a separate proof): a new mechanism and a new audit surface.

In addition, even with a private norm the **validator address, epoch and root remain public**, and the identity layer is still assumed; this is not anonymous admission.

## 4. What is not measured / not claimed

- **No Solidity verifier or on-chain gas** for the norm-private statement: it needs a new Groth16 key/fixture (`ic = 4`), a verifier with 3 public inputs, and a new registry/manager statement; the 4-public-input `AVIPRegistry.verifyThreshold` does not accept it. The delivery would require a new contract path and audit.
- **No ceremony/trusted setup**: the prototype uses the same public development seeds; the toxic waste is public and it carries no security claim.
- **No privacy against the sequencer/data layer** and no hidden identity; the tensor entries are re-derivable and the norm is one entry; a proof of threshold hides the exact value but not that the validator is admitted.
- **No fee redesign** is proposed here; the four options above are a design menu, not an adopted rule.
- **No claim that privacy is needed** for the protocol; this is a cost/feasibility result for the B option.

## 5. Decision and next steps

- **Privacy is not free and is not a drop-in:** the measured circuit is +17.3% constraints with similar proving time, but the current fee rule depends on revealing the norm. Adopting privacy requires a payment/stake redesign (bucket or commitment + range proof) and a new verifier/registry path.
- **Do not claim privacy for v0.3.1.** The delivered M4d statement publishes `certifiedNorm` and the paper says so.
- **If privacy is pursued:** choose a fee rule that does not invert to the norm (e.g. a small number of buckets), measure the multi-bucket circuit/verifier, build the fixture/on-chain test, and include the new statement in the ceremony/audit (W3). T1 identity/Sybil remains separate: private norm does not solve identity.

## 6. Reproduction

```bash
cd docs/research/experiments/privacy-circuit
./run.sh                 # builds a temp copy of src/zk + src/datalayer; never edits src/
```

The overlay adds `src/privacy.rs`, `src/bin/privacy_report.rs` and one `pub mod privacy;` line to `src/lib.rs` in the temporary copy. Raw output is committed; setup/prove timings vary with the machine.
