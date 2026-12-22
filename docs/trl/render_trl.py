#!/usr/bin/env python3
"""Render and validate the Diamond Framework TRL register.

Source of truth: docs/trl/trl-status.json
Outputs:
  - docs/trl/README.md
  - the block between <!-- TRL:START --> and <!-- TRL:END --> in README.md

Usage:
  python3 docs/trl/render_trl.py --check   # fail if generated views are stale
  python3 docs/trl/render_trl.py --write   # regenerate both views

No network, no clock, no writes in --check mode. CWD-independent.
"""
from __future__ import annotations

import argparse
import difflib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "docs" / "trl" / "trl-status.json"
FULL = ROOT / "docs" / "trl" / "README.md"
ROOT_README = ROOT / "README.md"
START = "<!-- TRL:START -->"
END = "<!-- TRL:END -->"


def load() -> dict:
    data = json.loads(DATA.read_text(encoding="utf-8"))
    validate(data)
    return data


def _nonempty_str(value, where: str) -> None:
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"{where} must be a non-empty string")


def validate(data: dict) -> None:
    if data.get("schema") != "diamond-trl/1":
        raise ValueError("schema must be 'diamond-trl/1'")
    for key in ("as_of", "release", "assessment", "method"):
        _nonempty_str(data.get(key), key)
    comps = data.get("components")
    if not isinstance(comps, list) or not comps:
        raise ValueError("components must be a non-empty list")
    ids = set()
    levels = {}
    for i, c in enumerate(comps):
        where = f"components[{i}]"
        for key in ("id", "name", "evidence", "gaps", "next_gate"):
            _nonempty_str(c.get(key), f"{where}.{key}")
        trl = c.get("trl")
        if not isinstance(trl, int) or not (1 <= trl <= 9):
            raise ValueError(f"{where}.trl must be an integer 1..9")
        if c["id"] in ids:
            raise ValueError(f"duplicate component id: {c['id']}")
        ids.add(c["id"])
        levels[c["id"]] = trl
        refs = c.get("refs")
        if not isinstance(refs, list) or not refs:
            raise ValueError(f"{where}.refs must be a non-empty list")
        for ref in refs:
            _nonempty_str(ref, f"{where}.refs[]")
            if ref.startswith(("http://", "https://")):
                continue
            rel = ref.split("#", 1)[0]
            if not (ROOT / rel).exists():
                raise ValueError(f"{where} cites missing path: {ref}")
    overall = data.get("overall") or {}
    if overall.get("min") != min(levels.values()) or overall.get("max") != max(levels.values()):
        raise ValueError("overall.min/max must match component TRL min/max")
    _nonempty_str(overall.get("label"), "overall.label")
    _nonempty_str(overall.get("summary"), "overall.summary")
    cp = data.get("critical_path")
    if not isinstance(cp, list) or not cp:
        raise ValueError("critical_path must be a non-empty list")
    for i, item in enumerate(cp):
        for key in ("id", "title", "actions", "exit"):
            _nonempty_str(item.get(key), f"critical_path[{i}].{key}")
    limits = data.get("limitations")
    if not isinstance(limits, list) or not limits:
        raise ValueError("limitations must be a non-empty list")
    for i, item in enumerate(limits):
        _nonempty_str(item, f"limitations[{i}]")
    hist = data.get("history")
    if not isinstance(hist, list) or not hist:
        raise ValueError("history must be a non-empty list")
    for i, h in enumerate(hist):
        if h.get("levels") != levels:
            raise ValueError(f"history[{i}].levels must match current component levels")
        for key in ("as_of", "release", "overall"):
            _nonempty_str(h.get(key), f"history[{i}].{key}")


def esc(value: str) -> str:
    return value.replace("|", "\\|").replace("\n", " ").strip()


def trl_label(n: int) -> str:
    return f"TRL {n}"


def overall_label(data: dict) -> str:
    return data["overall"]["label"].replace("-", "\u2013")


def render_full(data: dict) -> str:
    lines = []
    add = lines.append
    add(f"# Technology readiness (TRL) \u2014 {data['release']}")
    add("")
    add(f"**Assessment date:** {data['as_of']}  ")
    add(f"**Scope:** {data['release']}  ")
    add(f"**Overall:** **{overall_label(data)}**  ")
    add(f"**Type:** {data['assessment']}")
    add("")
    add(data["overall"]["summary"])
    add("")
    add("## Method")
    add("")
    add(data["method"])
    add("")
    add("This register is a living document: the JSON file is the source of truth, the tables are generated, and CI fails if the generated views are stale. See [Updating this register](#updating-this-register).")
    add("")
    add("## Component assessment")
    add("")
    add("| Component | TRL | Evidence in v0.3.1 | Gap to TRL 5 / next gate |")
    add("|---|---:|---|---|")
    for c in data["components"]:
        add(f"| {esc(c['name'])} | {trl_label(c['trl'])} | {esc(c['evidence'])} | {esc(c['gaps'])} **Next gate:** {esc(c['next_gate'])}. |")
    add("")
    add("### Evidence links")
    add("")
    for c in data["components"]:
        refs = []
        for ref in c["refs"]:
            if ref.startswith(("http://", "https://")):
                refs.append(f"[{ref}]({ref})")
            else:
                path, _, frag = ref.partition("#")
                label = ref
                refs.append(f"[{label}](../../{path}{('#' + frag) if frag else ''})")
        add(f"- **{esc(c['name'])}**: " + "; ".join(refs))
    add("")
    add("## Critical path to TRL 5")
    add("")
    add("TRL 5 requires validation in a relevant environment. The following gates are derived from the paper's stated limits and the repository's open items; they are not a promise of a schedule.")
    add("")
    for i, item in enumerate(data["critical_path"], 1):
        add(f"{i}. **{esc(item['title'])}** \u2014 {esc(item['actions'])}  ")
        add(f"   *Exit criterion:* {esc(item['exit'])}.")
    add("")
    add("## Limitations of this assessment")
    add("")
    for item in data["limitations"]:
        add(f"- {esc(item)}")
    add("")
    add("## History")
    add("")
    add("| Date | Release | Overall | TRL 4 components | TRL 3 components |")
    add("|---|---|---|---|---|")
    names = {c["id"]: c["name"] for c in data["components"]}
    for h in data["history"]:
        by = {}
        for cid, level in h["levels"].items():
            by.setdefault(level, []).append(names[cid])
        four = ", ".join(by.get(4, [])) or "\u2014"
        three = ", ".join(by.get(3, [])) or "\u2014"
        add(f"| {h['as_of']} | {h['release']} | {h['overall'].replace('-', chr(8211))} | {four} | {three} |")
    add("")
    add("Earlier releases are not retroactively re-scored. The baseline assessment starts at v0.3.1; future releases append a row to `history` after re-review.")
    add("")
    add("## Updating this register")
    add("")
    add("1. Edit `docs/trl/trl-status.json` (component level, evidence, gap, next gate, references, date, and a new `history` row for a release).")
    add("2. Run `python3 docs/trl/render_trl.py --write` to regenerate this file and the compact block in the root `README.md`.")
    add("3. Run `python3 docs/trl/render_trl.py --check`; CI runs the same check on every change to `docs/trl/` or `README.md`.")
    add("")
    add("The renderer validates TRL ranges, unique component IDs, evidence paths, history consistency, and the root README markers. It does not judge whether a TRL rating is correct; that review is the maintainer's and, for a future audit, an external reviewer's.")
    add("")
    return "\n".join(lines)


def render_root_block(data: dict) -> str:
    lines = []
    add = lines.append
    add(f"**Overall: {overall_label(data)}** \u2014 {data['overall']['summary']}")
    add("")
    add("| Component | TRL | Next gate |")
    add("|---|---:|---|")
    for c in data["components"]:
        add(f"| {esc(c['name'])} | {trl_label(c['trl'])} | {esc(c['next_gate'])} |")
    add("")
    add("Full evidence, gaps, critical path and method: [`docs/trl/README.md`](docs/trl/README.md) \u00b7 source of truth: [`docs/trl/trl-status.json`](docs/trl/trl-status.json). Self-assessment as of " + data["as_of"] + "; not an external audit. See [limitations](docs/trl/README.md#limitations-of-this-assessment) and [§7/§10](docs/paper/main.tex).")
    return "\n".join(lines)


def split_root(text: str):
    if text.count(START) != 1 or text.count(END) != 1:
        raise ValueError("README.md must contain exactly one TRL:START and one TRL:END marker")
    a = text.index(START) + len(START)
    b = text.index(END)
    if b < a:
        raise ValueError("README TRL markers are out of order")
    return text[:a], text[a:b], text[b:]


def expected_views(data: dict):
    full = render_full(data)
    # full file ends with exactly one newline
    full = full.rstrip("\n") + "\n"
    pre, _, post = split_root(ROOT_README.read_text(encoding="utf-8"))
    root = pre + "\n" + render_root_block(data) + "\n" + post
    return full, root


def show_diff(old: str, new: str, label: str) -> None:
    diff = list(difflib.unified_diff(old.splitlines(), new.splitlines(), fromfile=label, tofile=label + " (expected)", lineterm=""))
    for line in diff[:120]:
        print(line)
    if len(diff) > 120:
        print(f"... ({len(diff) - 120} more diff lines)")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    g = ap.add_mutually_exclusive_group()
    g.add_argument("--check", action="store_true", help="verify generated views")
    g.add_argument("--write", action="store_true", help="regenerate generated views")
    args = ap.parse_args()
    if not args.check and not args.write:
        ap.error("choose --check or --write")
    try:
        data = load()
        full, root = expected_views(data)
    except Exception as exc:  # fail closed with a clear message
        print(f"render_trl: FAIL: {exc}", file=sys.stderr)
        return 1
    if args.write:
        FULL.write_text(full, encoding="utf-8")
        ROOT_README.write_text(root, encoding="utf-8")
        print(f"render_trl: wrote {FULL.relative_to(ROOT)} and README.md TRL block")
        return 0
    stale = False
    if not FULL.is_file() or FULL.read_text(encoding="utf-8") != full:
        stale = True
        print(f"render_trl: {FULL.relative_to(ROOT)} is stale")
        if FULL.is_file():
            show_diff(FULL.read_text(encoding="utf-8"), full, str(FULL.relative_to(ROOT)))
    actual_root = ROOT_README.read_text(encoding="utf-8")
    if actual_root != root:
        stale = True
        print("render_trl: README.md TRL block is stale")
        show_diff(actual_root, root, "README.md")
    if stale:
        print("render_trl: run `python3 docs/trl/render_trl.py --write` and commit the result", file=sys.stderr)
        return 1
    print(f"render_trl: OK ({len(data['components'])} components, {len(data['history'])} history row(s))")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
