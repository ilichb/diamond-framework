# `integrations/avalanche/benchmarks/` — gas benchmarks

Status: **runnable, offline**. This is a self-contained Foundry project (its own
`foundry.toml`); it is not compiled together with the project rooted one level
up, and the on-chain code under `../contracts/` is not compiled here.

The numbers below are the ones the paper cites for the EVM precompile costs of
Groth16 verification, plus the raw artefacts they come from.

## What is measured

| Benchmark | Entry point | Result |
|-----------|-------------|--------|
| `ecAdd` precompile, EIP-196 (`0x06`) | `GasBenchmarks.benchEcAdd` | 292 gas |
| `ecMul` precompile, EIP-196 (`0x07`) | `GasBenchmarks.benchEcMul` | 6,142 gas |
| `ecPairing` k = 1, EIP-197 (`0x08`) | `GasBenchmarks.benchEcPairing(1)` | 79,142 gas |
| `ecPairing` k = 2, EIP-197 (`0x08`) | `GasBenchmarks.benchEcPairing(2)` | 113,142 gas |
| `ecPairing` k = 4, EIP-197 (`0x08`) | `GasBenchmarks.benchEcPairing(4)` | 181,142 gas |
| Poseidon-2 over BN254 (t = 2) | `GasBenchmarks.benchPoseidon2` | 104,963 gas (baseline); 100-constant sweep 104,543–105,033 |
| Tensor ingestion, `||T||_F^2` with N = 500 | `GasBenchmarks.benchmarkIngestFrobeniusNorm` | 428,064 gas (unoptimized) |

Cited in `docs/paper/main.tex` (§9, Evaluation) and
`docs/architecture/avalanche-integration.md` §3 for `ecAdd`, `ecMul` and
`ecPairing` k = 4; the remaining rows are raw artefacts only. Groth16
verification is composed of k = 4 pairings, so the paper's ~206k gas figure is
this pairing cost plus the surrounding logic. The measured values agree with
the EIP-196 / EIP-197 cost models; that cross-check is
`verification/eip_cost_check.py`.

## Reproduce

```shell
cd integrations/avalanche/benchmarks
forge build --offline
forge test -vv
```

No network access and no RPC are required. Each benchmark calls the precompile
directly with `staticcall` and measures the delta with `gasleft()`.

## Poseidon round-constant gas sweep

`benchPoseidon2WithSeed(seed)` runs the same measured permutation as
`benchPoseidon2`, but derives its 128 round constants deterministically from
`keccak256(abi.encodePacked(seed, r, i)) % P`. Constant generation is outside
the measured region. The new test measures seeds 1..100 and sorts the results:

```shell
cd integrations/avalanche/benchmarks
forge test --match-test test_poseidon2_constant_sweep -vv
```

Result (100 seeds, 2026-12-19, Foundry 1.5.1-stable, solc 0.8.33):

| Set | Gas |
|---|---:|
| Baseline `benchPoseidon2()` (placeholder constants) | 104,963 |
| Sweep minimum | 104,543 |
| Sweep median (100 values) | 104,809 |
| Sweep maximum | 105,033 |

The 490-gas spread quantifies the conditional-reduction effect; it does not
claim that the standard Poseidon round constants are uniformly random. Full
stdout: `results/poseidon_constant_sweep.txt`.

## Artefacts

| File | Compiler | Content |
|------|----------|---------|
| `results/gas_ingest_output.txt` | solc **0.8.24** | ingestion benchmark, unoptimized (foundry default) and optimized |
| `../benchmark_output.txt` | solc **0.8.33** | older run, pairing test with one `k` value |
| `../benchmark_output_v2.txt` | solc **0.8.33** | current run: `k` = 1…4, Poseidon-2 |

**Known discrepancy (gap B5).** The paper cites solc **0.8.33**
(`main.tex` §9) and the two `benchmark_output*.txt` artefacts were produced with
0.8.33, but `results/gas_ingest_output.txt` was produced with **0.8.24**. The
ingestion gas is the same under both versions (`MULMOD` and `ADD` cost does not
depend on operand values), but the artefact has *not* been regenerated under
0.8.33, so it is left untouched rather than edited by hand. Until it is
re-measured, treat that file as an 0.8.24 artefact. This repository's Foundry
projects pin 0.8.33, the version the paper cites.

## What is NOT tested here

- No threshold, admission, slashing or Merkle logic. Those belong to the
  `AVIPRegistry` / `AVIPValidatorManager` milestones; their tests live in
  `../test/`.
- The precompile inputs are trivial curve points, not real Groth16 proofs. Only
  the *cost* of the call is claimed here, never the soundness of a proof.
- `benchPoseidon2` uses the standard Poseidon structure (t = 2, RF = 8,
  RP = 56, x^5 S-box, Cauchy MDS) but deterministic placeholder round
  constants, not the literal standard ones. The EVM `MULMOD`/`ADD` opcode costs
  are value-independent, but this Solidity implementation's `_addF` performs a
  conditional modular reduction, so the measured gas can depend slightly on the
  constants. A 100-seed sweep is in the section below; 104,963 is the baseline
  with the placeholder constants, not a claim that all constant sets give the
  same gas.
- Teleporter / AWM latency is not measured: the Fuji C-Chain deployments do not
  include a deployed Subnet L1 or Teleporter/AWM transport
  (`avalanche-integration.md` §7). Recursive SNARK proving time is not measured
  because the recursive construction is not implemented; the M4d and V3 base
  circuits already exist, and no recursive proving time is claimed. Only the
  estimate is retained.
