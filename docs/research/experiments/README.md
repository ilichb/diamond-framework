# Research experiments

Deterministic scripts backing the research agenda. They are **not** part of the 41-script anchored verification manifest: they validate and combine committed evidence, and do not produce protocol claims or change contracts.

| Experiment | Script | Output | Check |
|---|---|---|---|
| T2 — Groth16 admission vs keccak inclusion | [`zk_vs_inclusion.py`](zk_vs_inclusion.py) | [`zk_vs_inclusion_output.txt`](zk_vs_inclusion_output.txt) | `python3 docs/research/experiments/zk_vs_inclusion.py --check` |

Run `--write` after changing evidence or the model; CI (`research.yml`) runs `--check` on changes under `docs/research/`.
