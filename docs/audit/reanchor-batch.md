# Re-anchor batch — deferred items

**Status:** open; do not execute piecemeal. One re-anchor, one OTS cycle.
**Scope:** items that touch sealed files or the external timestamp chain.
**Sealed files must not be edited until this batch is triggered.**

## Trigger

Execute this batch together when one of these happens:

1. the audit baseline is decided; or
2. the paper is about to be submitted to arXiv or a venue; or
3. a change to a sealed file is otherwise unavoidable.

Every re-anchor restarts the OpenTimestamps clock. Do not re-anchor for each item.

## Items

| # | File/area | Change | Why it is deferred |
|---|---|---|---|
| 1 | `docs/audit/content-audit-pending.md:515` | Replace "An independent agent measured" with a precise method statement (another AI instance, same operator). | Sealed file; wording also affects the "no external audit" claim. |
| 2 | `docs/audit/content-audit-pending.md` (handoff/session references) | Neutralize remaining references to the removed local methodology. | Sealed file. |
| 3 | `verification/audit-gate.sh:114` | Update the historical comment that names a retired local record. | Sealed file; code behavior unchanged. |
| 4 | `docs/paper/main.tex` | Lines 999, 1009, 1011, 1380, 1384, 1396 and the "Verified" wording at 1346/1542. | Paper text; must be coordinated with the claims. |
| 5 | `docs/paper/main.tex` / README | Add an explicit AI-use disclosure: tools used for drafting/code assistance; author responsible for verification. | Transparency; must be findable by reviewers. |
| 6 | script/lock hashes | Recompute the hashes of scripts and the requirements lock after the batch. | G2/G3 and output manifest. |
| 7 | G3 | Close the 35-of-38 gap. | Gate coverage. |
| 8 | G12 / OTS | Refresh the OpenTimestamps attestations after the new root. | External timestamp chain. |

## Procedure

1. Decide the audit baseline.
2. Edit the sealed files once.
3. Recompute the script/lock hashes.
4. Regenerate the output manifest and anchor root.
5. Run `dgate check --core`.
6. Re-anchor and update OTS.
7. Record the new root and receipt.
8. Do not rewrite the old receipts.

## Explicitly out of scope

- Release notes for already-published versions.
- Historical git commits; history is not rewritten.
- Zenodo deposits; those are immutable.
