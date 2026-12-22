# T2d — True recursive aggregation: what remains unmeasured

**Status:** feasibility note; **no recursive prover/verifier is implemented**; no claim.
**Last reviewed:** 2026-12-22
**Related:** [T2 cost model](zk-economics.md) · [T2c batch prototype](batch-verification.md) · [T2b inclusion design](inclusion-admission-design.md) · [roadmap W3](../roadmap.md#w3--production-cryptography-and-external-security-audit)

## 1. What “recursion” would have to do here

The delivered admission path is one Groth16 proof per validator (`M4d`, 4,827 constraints, BN254, 4 public inputs, 256 B proof). A recursive aggregation would produce **one constant-size proof** that attests to K such admission proofs, verified on-chain at roughly the cost of one proof. That is the only aggregation that can make the per-admission on-chain cost sublinear in K.

T2c measured **batch verification**: K proofs, K+3 pairings, still linear in K and still K × 256 B of proof material. It is **not** recursion and does not produce a constant-size proof.

## 2. Why it is a new build, not a flag

- **The 2-cycle is real.** BN254 has base field `F_p` and scalar field `F_r`; Grumpkin is a curve over `F_r` with scalar field `F_p`. A SNARK whose circuit field is `F_p` (a Grumpkin-based outer proof) can express the BN254 verifier's arithmetic — including the pairing check in `F_p`/`F_p^12` — **natively**. So the cycle is a viable direction, not a dead end.
- **The verifier gadget is not in the repo.** `ark-groth16` here provides prove/verify, not a Groth16 verifier circuit; there is no Grumpkin/recursive prover or pairing gadget in `src/zk` or `Cargo.lock` (`ark-ed-on-bn254` in the tree is Baby Jubjub for Pedersen, not the recursion curve). Implementing the pairing check, G1/G2 operations, public-input combination and key constants inside the outer circuit is a substantial build.
- **Alternative: non-native arithmetic in a BN254 outer circuit.** Emulating `F_p` (BN254 base) inside an `F_r` circuit needs non-native field arithmetic and a pairing gadget; there is no `ark-nonnative` dependency in the lockfile. This is also a new build.
- **No free shortcut.** The cycle does not supply the verifier gadget; a different proving system (Pasta/MNT/folding/STARK) would require re-proving M4d or a new statement, verifier, key/ceremony and audit. In all cases the current `Groth16Verifier`, fixtures and 41-script evidence would change.
- **Trusted setup and verifier key.** The outer proof needs its own proving/verifying key, setup/ceremony (or transparent setup), a Solidity verifier and a deployment. The current development key and ceremony gap (W3) apply.
- **No measured recursive path.** The paper's `~250k gas` and “tens of seconds” are explicit estimates for a deferred construction; no recursive prover/verifier or proving-time instrument exists here. A norm-private threshold prototype (T2e) exists, but privacy is orthogonal to recursion and does not provide aggregation.

## 3. What would have to be measured

If recursion is pursued, the decision needs, at minimum:

1. **Circuit/constraints** and proving time for the recursive step (one proof over K inner proofs, or a chain of recusions); memory and prover hardware.
2. **Proof size** and on-chain verifier gas for the recursive proof, under a realistic key (installed-key storage, cold/warm).
3. **End-to-end cost** for K validators: recursive proving + verification + calldata + manager overhead, versus K × inclusion (15,072 all-in) and versus K × individual Groth16 (306,253 cold).
4. **Break-even K** with measured numbers, not the 250k estimate; the T2 estimate (K ≥ 17) is only a target.
5. **Security/audit scope:** the recursive verifier, the key/ceremony, the statement binding, and the possibility of a malicious aggregator; batch/T2c's Fiat–Shamir challenge is not a recursive soundness proof.
6. **Migration cost:** the existing M4d `verifyThreshold` path, fixtures, tests, paper claims, registry slots (P-16), and the 41-script evidence would change; a new anchor/audit is required.

## 4. Options if recursion is chosen

| Option | What it requires | Cost/risk | Evidence today |
|---|---|---|---|
| Grumpkin-based outer SNARK (scalar field `F_p`) verifying BN254 Groth16 | BN254 pairing/verifier gadget over Grumpkin, outer prover/verifier, key/ceremony | Large circuit; proving time unmeasured; audit | Cycle is real; no gadget or code in repo |
| Non-native `F_p` verifier in a BN254 outer circuit | Non-native field arithmetic + pairing gadget, recursive verifier, key/ceremony | Large circuit; proving time likely high; audit | None; no non-native dependency in lockfile |
| Re-prove M4d in a cycle-friendly / transparent system | New circuit, verifier, key or transparent setup, Solidity verifier | New system; migration; audit | None |
| Folding/accumulation (e.g. Nova-style) over repeated admission | Folding scheme, decider circuit, new verifier | New code/audit; not a drop-in | None |
| Stay with batch verification (T2c) | Already measured; linear; no new key | 2.5× per-proof improvement; still ~9× inclusion | Measured; not sufficient on gas |
| Inclusion admission (T2b) | Root unification (D-7), manager checks, audit | Cheaper per entry; new admission path | Design only; not implemented |

## 5. Decision

- **Recursion is not established.** Do not claim a recursive premium, K ≥ 17 in practice, or a one-proof aggregation; the 250k estimate is unvalidated and T2c batch does not test it.
- **If B is pursued**, the next concrete step is a **small recursive prototype** using the Grumpkin outer curve (the cycle is real) or non-native arithmetic, with measured constraints, proving time and verifier gas; choose the proving system first, and scope the ceremony/audit before touching the production admission path.
- **Until then**, keep M4d as the delivered admission path; batch verification is a measured fallback but not a gas justification; inclusion remains the cheaper per-entry option (T2b).

## 6. Non-claims

- No recursive proof exists in this repository; no proving-time or one-proof gas figure is measured here.
- T2c batch verification is not recursion.
- The 250k estimate is not a measurement; K ≥ 17 is a target computed from it.
- No privacy property is provided by M4d or by batch verification; the tensor is public.
