# M4b proving-time measurement — TEMPLATE (NOT RUN)

**Status:** historical template; the measurement WAS executed on 2026-12-17. Actual evidence: `2026-12-17-m4b-prove.md` and `.csv`.
Command used:

```bash
python3 tools/measure_m4b_prove.py --runs 5
```

It writes `<date>-m4b-prove.csv` and `<date>-m4b-prove.md` with CPU, RAM, OS,
rustc/cargo, git HEAD, per-run setup/prove/verify and median/range of `prove`.

The 3.9 s figure is currently an observation from stderr (`src/zk/README.md:43`),
not a reproducible constant. Until this script is run with a described machine,
the paper wording must remain the alternative in `docs/audit/p5-cover-numbers.md`.
