#!/usr/bin/env python3
"""Inventory of milestone/plan/audit annotations in the Solidity contracts.

Read-only; prints per-file line counts for non-economic annotations so the
traceability document can be checked. Run:
  python3 docs/architecture/annotation_inventory.py
"""
import re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
CONTRACTS = ROOT / "integrations" / "avalanche" / "contracts"
PAT = re.compile(r"\b(?:M[0-9]+[a-z]?|§[0-9]+(?:\.[0-9]+)?|P-[0-9]+|R[0-9]-[0-9]|D-[0-9]|F-[0-9]+|C-[0-9]+)\b")
rows = []
for p in sorted(CONTRACTS.rglob("*.sol")):
    text = p.read_text()
    lines = [l for l in text.splitlines() if PAT.search(l)]
    if lines:
        rows.append((len(lines), len(text.splitlines()), str(p.relative_to(ROOT))))
rows.sort(reverse=True)
print("file,annotation_lines,total_lines")
for a, t, f in rows:
    print(f"{f},{a},{t}")
print(f"TOTAL,{sum(r[0] for r in rows)},{sum(r[1] for r in rows)}")
