# Diamond Framework — reviewer packet

**Status:** research integration on Avalanche Fuji; not a production system.
**Reviewer goal:** decide whether the current evidence is worth a technical
conversation, and identify the next integration experiment.

## One-page summary

Diamond proposes hybrid collateral for an Avalanche L1 validator: stake plus a
non-transferable, verifiable reputation commitment. The claim is about the
**Cost of Attack per unit of locked capital**, not about lowering the capital
entry barrier.

The current Fuji deployment is the phase-2 registry/vault/manager/verifier set.
The admission path is still closed because no epoch commitment has been posted;
a verifier and a development Groth16 key are installed, but no end-to-end
admission has been demonstrated.

## What exists

| Piece | State |
|---|---|
| M4d circuit | Rust/arkworks, BN254; 4 public inputs; `ic = 5`; 4,827 constraints |
| Verifier | `Groth16Verifier` at `0x125f2054EaCFbd9e34F991cF7A437b3dC95E3eCa` |
| Registry | `0x8DE8C8436D0cc9ED85ea630D5324B8A580EAd69a` |
| Vault | `0xD560F40BfEd79D8a3b39279fc5Cd8149f71b7e60` |
| Sink | `0xE0297ab12fa987841e581B54bD7fC0969483fA4d` |
| Verifier key digest | `0x018ce1b832c244ea2697e03f964c5f7e393bd88e2624ad6cd72de5a9dd3a319d` |
| Token | `MockBurnableERC20` on testnet; token address in deployment artifacts |
| Foundry suite | 354 passed, 0 failed, 1 skipped (355) |
| Lean portfolio | 7 machine-checked theorems; public repo `ilichb/diamond-lean` |
| Deep invariant profile | 24/24 passed at 512 runs × 256 depth |
| Historical evidence | `docs/audit/test-registry/TR-001..TR-004` |

The exact key digest, deployment transactions and chain reads live in
`integrations/avalanche/scripts/fuji_20261024/` and the deployment artifacts.

## What a reviewer can reproduce

```bash
git clone https://github.com/ilichb/diamond-framework.git
cd diamond-framework
git submodule update --init --recursive
cd integrations/avalanche
forge fmt --check
forge build
forge test
```

Expected: build clean, **354 passed, 1 skipped**. The skip is
`SafeForkTest.setUp()` without `FUJI_RPC_URL`.

For the gate:

```bash
cd ../..
bash verification/audit-gate.sh
```

The local gate is G1–G11; it is not a substitute for an external review.

Lean verification is a separate public repository:

```bash
git clone https://github.com/ilichb/diamond-lean
cd diamond-lean
lake exe cache get
lake build
./scripts/check.sh
```

Expected: seven theorems, no `sorry`, allowed axioms only.

## Evidence map

- `docs/audit/test-registry/TR-001.md` — backing invariant and Halmos branch;
  status **inconclusive**, not a violation.
- `docs/audit/test-registry/TR-002.md` — handler completeness, donations and
  both sink variants: `MockFundSink` (supported variant) and `AVIPBurnSink`
  (reference).
- `docs/audit/test-registry/TR-003.md` — deep profile; 24/24 tests pass, but the
  effective-action measurement is a sample over 20/11 hook observations, not an
  aggregate over the 512 internal runs.
- `docs/audit/test-registry/TR-004.md` — historical dry-run/verification
  digests; MD5 historical values, current SHA-256, and the archived prefix.
- `docs/audit/static-analysis-findings.md` — Slither results and the existing
  triage.
- `docs/audit/reanchor-batch.md` — items deferred to one re-anchor.
- `integrations/avalanche/README.md` — forge-std submodule bootstrap and local
  build.
- `README.md` — repository overview, limitations and AI-use disclosure.

## Known limits and open questions

1. **Development key.** The Fuji verifier uses the deterministic M4d key; there is
   no ceremony. Accepted proofs demonstrate integration, not a production
   security property.
2. **Testnet token.** The Fuji token is `MockBurnableERC20` with public mint.
   Its stake has no economic value.
3. **Admission not demonstrated.** `verifyThreshold` still reverts
   `UnknownEpoch` until an epoch is posted and a proof is submitted.
4. **Halmos is partial.** 8/9 invariants pass; one branch was cut off by an
   external timeout and is not a confirmed violation.
5. **Effective fuzzing coverage.** The deep profile passes, but the
   `afterInvariant` hook is not per-run; do not read the sample as 512-run
   coverage.
6. **R1CS/statement freeze not merged.** `feat/r1cs-freeze` must reproduce the
   Fuji digest, be deterministic in `ci-rust`, and pass document review before it
   is presented.
7. **ACP-99 gap not answered.** There is no claim that Diamond is already an
   ACP-99 security module; that integration spike is the next technical question.
8. **M7d** (Teleporter/AWM transport) is not part of this packet.
9. **Paper lag.** The paper is v0.2.3; the re-anchor batch records the pending
   claims and corrections.
10. **CoreV integration.** Diamond and CoreV are separate; no validator
    admission reads a CoreV score today.

## Questions for Avalanche developers

1. Is the ACP-99 security-module pattern the right integration point for a
   validator admission that requires an external proof?
2. Would a testnet pilot with a development key and a mock token be useful, or
   would the trust assumptions make it premature?
3. What is the smallest Fuji demonstration that would make a technical
   conversation worthwhile: epoch + admission, negative paths, or only the
   verifier/key evidence?
4. Which L1 or validator-manager team should see this first?

## What would count as progress

- a reproducible Fuji epoch + admission;
- three negative paths and a penalty path with transaction hashes;
- gas compared with the standard `ValidatorManager`;
- an ACP-99 spike and a written gap memo;
- the paper/re-anchor batch completed.

Until then, the honest description is: **a reproducible research integration
with measured components, not a protocol ready for adoption.**
