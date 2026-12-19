# Secret-scan scope and findings

**Status:** audit record; not a paper claim. **Tool:** gitleaks 8.30.1.
**Scan:** full history, 561 commits, 2026-12-14.
**Findings:** 42 `generic-api-key` findings, classified as **non-secret** after
derivation and targeted search. The scan is not evidence about exposures outside
the repository (chats, terminals, logs, CI systems or credentials outside git).

## What the repository CI runs

`.github/workflows/ci-verify.yml` runs gitleaks as an **informative** job
(`continue-on-error: true`) with `--no-git` over the current tree only. It does
not pin gitleaks 8.30.1 and it does not run the full history. The full-history
statement above comes from the 2026-12-14 scan, not from that CI job.

## Use

Do not present this as "no incident", "never exposed" or a clean bill of health.
The 42 findings are non-secret, not absent; their classification and the targeted
search are the evidence for the non-secret disposition. For release notes, say
only what the scan supports; key-custody audit status remains separate.
