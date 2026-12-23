# Contributing

## Core Rules

1. **Every quantitative claim requires a script.**
   If you add a number to a document, the script that produced it must be in `verification/`.

2. **Every script requires a stated sample size.**
   Monte Carlo results must declare `N_REPLICATES`. Empirical quantiles must declare the method (empirical, Wilson, etc.).

3. **Every script requires reproducible output.**
   Scripts must be deterministic given a seed. The seed must be declared.

4. **Conjectures must be labeled as such.**
   Use `[CONJECTURE]` suffix in documents for claims without numerical backing.

## Workflow

1. Fork the repository.
2. Create a feature branch: `git checkout -b feature/your-contribution`.
3. Add your change with a corresponding script if it is quantitative.
4. Run the script and commit both the script and its output summary.
5. Open a pull request with:
   - What you changed and why.
   - Which claim it affects.
   - The script output that supports the change.

## What we will not merge

- Quantitative claims without scripts.
- Changes to the paper's theorems without numerical verification.
- Code in `integrations/avalanche/` without unit tests and a statement of what is tested vs untested.
- Marketing language. This is a research repository.

## Honesty policy

This project documents its own errors. If you find a claim that is not
reproducible, open an issue with the label `falsification`. We will correct
the claim or remove it.

## Release branch and PR flow (after v0.3.1)

`main` is the release/evidence history. **After 2026-12-22, changes to `main` go through a branch and a pull request**, not direct pushes; earlier direct commits are not rewritten.

1. Branch from `origin/main`: `docs/…`, `research/…`, `fix/…`, `release/…`.
2. Keep a change small and scoped; do not mix a correction with a re-anchor or a release.
3. Run the relevant checks: audit gate (`dgate check` / `verification/audit-gate.sh`), `python3 docs/trl/render_trl.py --check`, the affected research/Foundry tests, and `Research experiments`; for sealed files run `verification/run_all.sh` and `fase0_anchor.sh` before re-anchoring.
4. Open a PR with: what changed, why, evidence/commands, what is not claimed, and whether any anchor/tag/DOI is affected.
5. Wait for CI; merge through the PR. Never rewrite `main`, a tag, the anchor or the DOI history.
6. Release/tag/DOI changes are a separate, explicit release PR; no release from a research branch.

`main` is not branch-protected at the GitHub setting level (verified 2026-12-22); this is a convention. Enable protection (require PR + checks) when the repository has more than one writer. Private strategy/prospect files stay outside the public repo. The v0.3.1 tag and artifact are immutable history; corrections are new commits/releases, not tag moves.
