# Key custody and secret-scan scope (audit record)

This note is an operational audit record, not a paper claim. It was moved out of
the v0.3.0 paper (Release Scope and summary table).

**Key custody was not audited.** There is no audited encrypted key backup and no
rotation verified in a private environment; the paper makes no claim that key
custody is safe or audited.

The December 2026 gitleaks record is in `docs/audit/secret-scan.md`: tool 8.30.1,
full history, 561 commits, 2026-12-14, 42 `generic-api-key` findings classified as
non-secret after derivation and targeted search. That record is not a claim about
exposure outside the repository (chats, terminals, logs, CI systems or credentials
outside git), and it is not a claim of "no incident".

The exposure of the old deployer key outside the repository remains **not verified**.
