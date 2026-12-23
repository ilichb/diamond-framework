# Internal review of v0.3.0 paper vs repo (2026-12-20) — summary

**Nature:** **internal, AI-assisted review**, not an external audit and not an independent human audit. Five review agents covered the 1,725-line v0.3.0 paper against `origin/main` (`6363d96`): four line-range reviewers (`audit-paper-1..4`) and one mechanical reviewer. The original local pack is `/home/ilich/Escritorio/paper-repo-audit-2026-12-20/`; the consolidated findings are copied here as [`2026-12-20-internal-review-findings.csv`](2026-12-20-internal-review-findings.csv).
**Use of words:** “audit” in old notes/`.zenodo.json` descriptions refers to this internal review; it must not be read as an external security audit. v0.3.2 must say so in the metadata/notes.

## Counts

- **38 findings:** **7 P0**, **27 P1**, **4 M** (34 P0/P1 + 4 mechanical).
- Coverage: 1,725/1,725 paper lines, 4 ranges + mechanical checks (paths, labels, citations, hashes, counts).
- Original report: `AUDIT-REPORT.md` (local); findings: `findings.csv`; fixes plan: `fixes/PLAN.md`.

## P0 findings and disposition in v0.3.1

| ID | Area | Finding | Disposition |
|---|---|---|---|
| P0-01 | Freshness/fraud latency | Contract only bounds declared `changedEntries`; “nine epochs/freshness caps k” unsupported (P-12/P-21) | Paper limits corrected; F-023 added; P-12 Merkle diff and P-21 age prototypes; **open** |
| P0-02 | Fee/IR | Optimum computed on inadmissible `T=0`; admissible optimum `23/300=0.07667`, deployed 0.05 is lower bound | F-024; paper corrected; `admissible_fee.py` committed |
| P0-03 | Positivity | Universal “0/100,000” from one clipped set | F-027; analytic vs simulation separated; sweep evidence committed |
| P0-04 | Bootstrap | 0.76 from wrong operating point/model set; attribution to reference simulation | F-025; 0.5850 at declared selection; `compare_reputation_models_reference.py` |
| P0-05 | Tucker provenance | 200-draw and `(4,5,5)` lacked committed script | F-026; script extended; 0.847899–0.938071/0.891842; `(4,5,5)` committed |
| P0-06 | Data layer | Derived 50/7.07/C_R argument without script; C_R confusion | F-023; `freshness_budget.py`; C_R argument withdrawn; paper corrected |
| P0-07 | Circuit scope | Text said circuit verifies global norm; M4d is per-validator leaf | Paper corrected to M4d (4,827) vs V3 global (94,438) |

## P1 (27) and M (4)

- P1 areas: freshness second line; fee/IR; V3 gas; M4d gas; EIP-1108; ZK domain; bridge/roots; succinctness/§10; collusion degrees/identity/seeds; data-layer events; runtime; Fuji narrative; custody/third-owner caveat; Halmos table; Lean scope; F-log; stability/DT; RT-02/WAD; registry metadata; prose/typos. Full text in the CSV.
- v0.3.1 notes/F-log record the bulk corrections (F-012/F-018/F-022/F-023…F-027; paper §3/§6/§8/§9; claims). **Not all were independently re-verified here.**
- **Residual v0.3.2 items from this review:** RMT degree explanation (generator holds `p_out`, so background degree rises from 20 to 27.21 under H1; text reports but does not explain); 233,104 V3 warm gas provenance (in `2026-10-20-pocs`, **not** in `2026-10-28-v3-vs-m4d-gas`); F-024/F-025/F-026 not cited by ID in `main.tex`; audit-gate sealed comment “38”/fallback; wording “audit” in release metadata.
- M-01..M-04: mechanical PASS with minor path/metadata/worktree/DOI notes; DOI resolved when deposited; see CSV.

## What this does and does not establish

- It documents that an internal review occurred and lists its findings/dispositions; it is **not** external validation, not a security audit, and not a guarantee that every P1 was closed correctly.
- v0.3.1 remains the deposited artifact; its tag/DOI/anchor are unchanged. Corrections that require paper/metadata changes belong to v0.3.2.
