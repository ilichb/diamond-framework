# v0.3.0 PR — commit map (draft, PR not opened)

**Base:** `main` `e3f2ea3`. **Head:** `7b44b74` at time of the CI run below.
**Status:** PR not opened; no merge, no tag, no Zenodo deposit. CI manual
`workflow_dispatch` on `audit/gap01-numbers`: run `50546413216`, **success**
(38-output job 28m49s; scanners success). `ci/verify-pr-paths` is already merged
into `main` via PR #8 (`e3f2ea3`); its remote branch is deleted.

The grouping below is a primary grouping; some commits touch more than one area
(especially paper, registry, provenance, and documentation).

## Paper

- `ceebaca` docs(audit): add verified paper inputs for v0.3.0
- `a93d860` docs(paper): apply the v0.3.0 editorial batch
- `3849fda` paper: scope key custody wording; refresh frozen PDF and erase hashes
- `ae0afc2` paper: scope verification wording and refresh frozen artifact
- `24e7171` docs: refresh v0.2.3 to v0.3.0 paper diff
- `793c4d6` paper: remove unregistered script-count tokens; refresh artifact
- `34df124` docs: refresh final v0.3.0 paper diff
- `c14f982` paper: restore 38 script count and register it against output manifest
- `f0c2c94` paper: rebuild after 38/secret-scan changes; update claim counts

## Registro y procedencia

- `7b2bbc6` audit(numbers): close numeric provenance coverage
- `29c6772` audit(numbers): cover suffixed numbers and re-anchor
- `7e3c3a3` audit(numbers): remap v0.3.0 claim registry and close numeric coverage
- `296bbdf` audit(gap01): apply class-A provenance checker, X1/X3 decisions and P5 notes
- `e385d2b` audit(gap01): add measurement scripts, label review and updated dispositions
- `58348c5` audit(gap01): persist per-run stderr in measurement script
- `297f55e` audit(gap01): record M4b timing, M4d count and closure evidence
- `45e1fde` audit(gap01): baseline provenance fixes and orchestration plan
- `0e49f68` audit(gap01): close provenance with full 1,286-row disposition table
- `0aaad68` docs(audit): replace stale provenance summary with closure table

## Halmos

- `fdb2353` audit(gap01): record bounded Halmos PASS and open five-actor model
- `f06b725` docs(audit): update status with provenance closure and Halmos bounded PASS
- `4f774cc` audit(halmos): record long five-actor run without verdict
- `ff97d10` audit: record Halmos actor-depth boundary table
- `13a89ce` audit(halmos): record solver parameters and 2x1 higher-limit timeout
- `fd7db7b` docs: correct G3 README and Halmos bounds interpretation
- `d699df0` audit(halmos): record isolated higher-assertion 2x1 timeout

## G3 / determinismo

- `67fe371` audit(gap02): record 38/38 determinism coverage check
- `718eee6` audit(gap02): declare 38/38 determinism coverage and plan P5 gate check
- `39e502f` audit(gap02): enforce 38/38 determinism coverage and record full run
- `003ea10` docs(audit): explain G3 38/38 determinism closure

## Metadatos y release

- `7758f2b` docs(audit): add v0.3.0 release plan and open decisions
- `fe2c66d` release: identify v0.3.0 metadata and current version
- `775a92c` release: freeze v0.3.0 artifact and add release notes
- `ee6cf88` release: point deposit check at v0.3.0 and previous v0.2.3
- `498f9ca` release: add v0.3.0 deposit checklist and publication status
- `d077316` release: restore historical README rows and update v0.3.0 hashes
- `6ebba2d` docs: update review table and release verification state
- `23d82e3` audit: record sealed-pair delta and releases README diff vs 3849fda
- `99266cd` release: fix v0.3.0 README hashes and refresh diff

## Auditoría / documentación

- `62f6dfb` audit(gap03): run SafeForkTest with RPC and close B-9
- `53dfbb1` audit(gap03): record full Foundry suite with RPC (355/0/0)
- `69395ba` docs(audit): record Diamond status and v0.3.0 readiness
- `ba6b67f` docs(audit): reconcile measurement scripts with executed evidence
- `e5e3180` docs(audit): update final status for v0.3.0 package
- `be3ca62` docs: scoped secret-scan statement, errata section and 38% verification rate
- `c6e37fd` docs: replace no-incident key claims with scoped gitleaks statement
- `c33151c` docs: fix residual no-incident wording
- `2f5d0ed` audit: close remaining re-anchor documentation items
- `7e153d8` docs: add consolidated v0.3.0 review responses
- `96fbc5a` audit: finalize impersonal secret-scan record and review wording
- `32df2ab` docs: refresh diff after secret-scan and 38 edits

## Ancla

- `2affaf6` anchor: seal v0.3.0 root (11 pairs)
- `efcba66` anchor: record v0.3.0 root receipt and notes

## Benchmarks y correcciones clase A

- `7b44b74` benchmarks: correct stale limits and measure Poseidon constant sweep

## CI manual

- Run `50546413216`, `workflow_dispatch` on `audit/gap01-numbers`.
- 38-output comparison: **success** (28m49s); scanners: success.
- `ci/verify-pr-paths` is merged in `main` via PR #8; remote branch deleted.
