# T2d — True recursive aggregation: what remains unmeasured

**Status:** feasibility note; **no recursive prover/verifier is implemented**; no claim.
**Last reviewed:** 2026-12-22
**Related:** [T2 cost model](zk-economics.md) · [T2c batch prototype](batch-verification.md) · [T2b inclusion design](inclusion-admission-design.md) · [roadmap W3](../roadmap.md#w3--production-cryptography-and-external-security-audit)

## 1. What “recursion” would have to do here

The delivered admission path is one Groth16 proof per validator (`M4d`, 4,827 constraints, BN254, 4 public inputs, 256 B proof). A recursive aggregation would produce **one constant-size proof** that attests to K such admission proofs, verified on-chain at roughly the cost of one proof. That is the only aggregation that can make the per-admission on-chain cost sublinear in K.

T2c measured **batch verification**: K proofs, K+3 pairings, still linear in K and still K × 256 B of proof material. It is **not** recursion and does not produce a constant-size proof.

## 2. Why it is a new build, not a flag

- **Field mismatch.** M4d is a Groth16 circuit over BN254. Its verifier checks pairings in the BN254 base field `F_q` (and G1/G2). A recursive circuit over a different field (e.g. BN254 scalar `F_r`, or a cycle-friendly curve) cannot natively multiply `F_q` elements; it needs **non-native field arithmetic** (or a curve/cycle where the inner verifier's fields are native).
- **Pairing in-circuit.** The inner verifier does a pairing check; a recursive circuit must implement that check, the G1/G2 group operations, the public-input linear combination, and the key/IC constants. This is a substantial circuit, not a wrapper around `Groth16Verifier`.
- **No cycle shortcut on BN254.** BN254/Grumpkin is a 2-cycle of curves, but the inner Groth16 pairing lives over `F_q`; the cycle alone does not make the pairing native in `F_r`. A cycle-friendly proving system (MNT4/6, Pasta, or a folding/STARK scheme) would require **re-proving M4d in that system**, with a new circuit, verifier, key/ceremony and audit.
- **Trusted setup and verifier key.** A recursive proof needs its own proving/verifying key, a setup/ceremony (or a transparent setup if a different system is used), a Solidity verifier and a new deployment. The current development key and ceremony gap (W3) apply.
- **No existing module.** `src/zk` contains M4d/M4b/V3 Groth16 code and Bulletproofs; there is no recursive prover/verifier, no non-native arithmetic dependency in `Cargo.lock`, and no proving-time instrument for a recursive statement. The paper's `~250k gas` and “tens of seconds” are explicit estimates for a deferred construction.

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
| Non-native verifier in a recursive SNARK (e.g. Groth16/Plonk over `F_r` verifying BN254) | Non-native `F_q` arithmetic, pairing gadget, recursive verifier, key/ceremony | Large circuit; proving time likely high; audit | None; no code in repo |
| Re-prove M4d in a cycle-friendly / transparent system | New circuit, verifier, key or transparent setup, Solidity verifier | New system; migration; audit | None |
| Folding/accumulation (e.g. Nova-style) over repeated admission | Folding scheme, decider circuit, new verifier | New code/audit; not a drop-in | None |
| Stay with batch verification (T2c) | Already measured; linear; no new key | 2.5× per-proof improvement; still ~9× inclusion | Measured; not sufficient on gas |
| Inclusion admission (T2b) | Root unification (D-7), manager checks, audit | Cheaper per entry; new admission path | Design only; not implemented |

## 5. Decision

- **Recursion is not established.** Do not claim a recursive premium, K ≥ 17 in practice, or a one-proof aggregation; the 250k estimate is unvalidated and T2c batch does not test it.
- **If B is pursued**, the next concrete step is a **small recursive prototype** (non-native or cycle-friendly) with measured constraints, proving time and verifier gas; choose the proving system first, and scope the ceremony/audit before touching the production admission path.
- **Until then**, keep M4d as the delivered admission path; batch verification is a measured fallback but not a gas justification; inclusion remains the cheaper per-entry option (T2b).

## 6. Non-claims

- No recursive proof exists in this repository; no proving-time or one-proof gas figure is measured here.
- T2c batch verification is not recursion.
- The 250k estimate is not a measurement; K ≥ 17 is a target computed from it.
- No privacy property is provided by M4d or by batch verification; the tensor is public.
