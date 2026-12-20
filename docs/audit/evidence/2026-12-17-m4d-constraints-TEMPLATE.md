# M4d constraint count — TEMPLATE (NOT RUN)

**Status:** historical template; the count WAS executed on 2026-12-17. Actual evidence: `2026-12-17-m4d-constraints.md` (4,827; fixture unchanged).
Command used:

```bash
python3 tools/count_m4d_constraints.py
```

It runs `m4d-fixture`, captures `constraints : N` from stderr, snapshots the
fixture SHA-256 before/after, and writes `<date>-m4d-constraints.md`.

The 4,827 count is currently documented in
`docs/audit/audit-2026-10-20-in-progress.md:119` and
`integrations/avalanche/test/M4dRealKey.t.sol:40`; there is no committed
`m4d_output` file yet. This script closes that artifact gap.
