# Reputation endpoint — contract v0

**Status:** proposal. No implementation in this branch.

## Data source: what is real today

| Data | Source | Status |
|---|---|---|
| `epoch`, `statementRoot`, `commitmentRoot`, `changedEntries`, `sourceChainId`, `formulaDigest`, `timestamp` | `AVIPRegistry.CommitmentPosted` and getters, Fuji chain 43113, registry `0x8DE8C8436D0cc9ED85ea630D5324B8A580EAd69a` | Contract deployed; **no epoch posted** |
| `norm` per validator | Tensor/entries from the data layer (`src/datalayer`), indexed into Postgres | **Not implemented**: no RPC/DB client in the crate, only fixtures and in-memory `Epoch` |
| Proof verification | `verifyThreshold` / M4d verifier | Development key; no ceremony, no certified admission |

Measured on 2026-12-07 through the public Fuji RPC:

```text
latestEpoch()            = 2^256 - 1   (no epoch committed)
statementRootOf(0)       = 0
commitmentOf(0)          = 0
changedEntriesOf(0)      = 0
```

So a real endpoint has **no reputation data to serve from Fuji today**. Epoch
roots are authoritative once a sequencer posts them; per-validator norms need a
real indexer that folds the same event log into the tensor. The registry stores
roots, not entries, and cannot derive a norm.

## Proposed surface

```http
GET /v1/validators/{address}/reputation?epoch=latest
```

```json
{
  "validator": "0x…",
  "epoch": 7,
  "norm_wad": "125000000000000000",
  "statement_root": "0x…",
  "commitment_root": "0x…",
  "changed_entries": 50,
  "source_chain_id": "0x…",
  "formula_digest": "0x…",
  "block_number": 59935785,
  "block_hash": "0x…",
  "tx_hash": "0x…",
  "indexed_at": "2026-12-07T22:00:00Z",
  "freshness": {"lag_blocks": 3, "stale": false},
  "proof_status": "not_checked",
  "data_source": "avalanche-fuji:43113/AVIPRegistry+indexer"
}
```

Rules:

- `norm_wad` is a decimal string, never a float.
- `proof_status` is `not_checked` until a real verifier/ceremony exists. It is
  never `verified` with the development key.
- `404` unknown epoch or validator; `409` validator absent from the tensor; `503`
  indexer unavailable or behind, with `Retry-After`.
- No synthetic data: without the tensor, serve epoch roots only, or `503`.

## T1-M1 dependency

| Surface | Depends on T1-M1? |
|---|---|
| `epoch`/roots from `CommitmentPosted` and getters | **No** |
| `norm` from indexed tensor | **No**; depends on the missing indexer/data layer |
| `proof_status: verified`, `admitted` | **Yes**: P-08, verifier/ceremony, T1-M1/T1-M3 |
| `admit`/`slash` decisions | **Yes**: P-32, P-05/B-1, P-09/B-5/B-7, guardian/pause |

T1-M1 holds P-32, P-05/B-1, P-26, P-09 with B-5/B-7, and the guardian rotation and
pause. None of those blocks a **read-only historical** endpoint that serves roots
and an indexed norm labelled `proof_status: not_checked`. They do block any claim
of admission or verification.

## Decision

Ship the read-only endpoint only after a sequencer has posted at least one epoch
and the indexer has a real tensor. Until then the honest responses are `404`/`503`.
The admission/verification fields wait for T1-M1, the ceremony and T1-M3.
