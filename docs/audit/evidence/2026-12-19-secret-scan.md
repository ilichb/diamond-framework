# Secret-scan statement — scoped

**Date:** 2026-12-19. **Scope:** repository evidence and author report.

## What the repository contains

`.github/workflows/ci-verify.yml` runs a **gitleaks** job that is explicitly
informative (`continue-on-error: true`) and scans the current tree, not history:

```yaml
docker run --rm -v "$PWD:/repo" \
  zricethezav/gitleaks@sha256:f44e526acc67786b7476db413edb993ce2d152660d32fb3eb48d9bca06fa83f8 \
  detect --source=/repo --no-git -v || true
```

It does not pin gitleaks 8.30.1 and does not record a full-history log. No
versioned `gitleaks 8.30.1` output was found in the repository.

## What the author reports

The author reports a **gitleaks 8.30.1** scan over the **full history** with no
private keys and no GitHub tokens found. The scan date is not recorded in the
repository; it must be supplied by the author before this is cited with a date.

## What can and cannot be claimed

- Can be written: “Author-reported gitleaks 8.30.1 full-history scan: no private
  keys or GitHub tokens found (date to be confirmed).”
- Cannot be written: “no incident”, “keys were never exposed outside the
  repository”, or any claim covering chats, terminals, logs, CI systems or
  credentials outside the repository.
- The repository’s CI gitleaks job only supports “informative current-tree scan
  configured”; it does not support the full-history statement.
