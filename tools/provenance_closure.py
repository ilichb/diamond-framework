#!/usr/bin/env python3
"""Build the full provenance-closure disposition table for the 1,286 claims.

The mechanical checker (`provenance_check.py`) answers two questions: does a
token match a committed output literally or within its rounding interval, and
(for <=2-significant-digit tokens) is the label anchored?  This script turns
that evidence plus the reviewed disposition overrides in
`tools/provenance-dispositions.csv` into one final disposition per registry
row.

Dispositions:
  verified_literal | verified_rounded | derived | measured |
  definition_parameter | reference | estimate | historical | errata_p5

`unresolved` is deliberately not a disposition.  The script fails closed if a
row cannot be assigned.

Usage:
    python3 tools/provenance_closure.py [--root .] [--out CSV]
"""
from __future__ import annotations

import argparse
import csv
import re
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import provenance_check as pc  # noqa: E402

ALLOWED = (
    "verified_literal", "verified_rounded", "derived", "measured",
    "definition_parameter", "reference", "estimate", "historical", "errata_p5",
)

FIELDS = ["id", "line", "token", "section", "class", "evidence",
          "disposition", "evidence_for_disposition", "note"]

# Section/table labels that make a numeric token a reference, not a claim.
REF_LABEL = re.compile(r"(?:Section|Sections|Table|Tables|Appendix|Theorem|"
                       r"Definition|Lemma|Proposition|Corollary|Eq\.|Equation|"
                       r"scenario|Scenario|Step|step|§|\\(?:auto)?ref)\s*[~{]?\s*$")
BIB = re.compile(r"\\bibitem|\\begin\{thebibliography\}")
NOTATION = re.compile(r"(?:\\times|×)\s*10\^?|10\^\{")


def _find_token(line: str, token: str) -> int:
    """Locate a registry token in a source line (best effort)."""
    cands = [token, token.replace(",", ""), token.replace(" ", "")]
    for c in cands:
        i = line.find(c)
        if i >= 0:
            return i
    return -1


def _is_reference(row, line: str) -> bool:
    token = row["token"]
    i = _find_token(line, token)
    if i < 0:
        return False
    before = line[max(0, i - 45):i]
    if REF_LABEL.search(before):
        return True
    if line.lstrip().startswith("Sections") and re.match(r"^\d+(?:\.\d+)?$", token):
        return True
    if NOTATION.search(line) and token in {"10", "6", "18"}:
        return True
    return False


def _source_line(chk: pc.Checker, row):
    n = int(row["line"])
    if row["section"].startswith("F-log "):
        return chk.flog[n - 1] if 0 < n <= len(chk.flog) else ""
    return chk.paper[n - 1] if 0 < n <= len(chk.paper) else ""


def _weak(token: str) -> bool:
    base, base_s, _ = pc.token_parts(token)
    if base is None or base_s is None:
        return False
    return (pc.sig_figs(base_s) or 0) <= 2


def _rel_source(src, root):
    if not src:
        return src
    path, sep, lineno = src.rpartition(":")
    if not sep or not path:
        path, lineno = src, ""
    try:
        rel = Path(path).resolve().relative_to(root.resolve())
        return str(rel) + (":" + lineno if lineno else "")
    except (ValueError, OSError):
        return src


def _default_evidence(chk, row, status, src, root):
    n = row["line"]
    base = ("docs/audit/numerical-verification.md:%s" % n
            if row["section"].startswith("F-log ")
            else "docs/paper/main.tex:%s" % n)
    if status in ("literal", "rounded") and src:
        return _rel_source(src, root)
    return base


def build_rows(root: Path):
    chk = pc.Checker(root)
    results = chk.run()
    reg = {r["id"]: r for r in chk.rows}
    overrides = {}
    op = root / "tools/provenance-dispositions.csv"
    if op.is_file():
        with op.open(newline="", encoding="utf-8") as fh:
            for r in csv.DictReader(fh):
                overrides[r["id"]] = r

    out = []
    for row, typ, status, src in results:
        rid = row["id"]
        mapping = chk.mapping.get(rid, {})
        line = _source_line(chk, row)
        if rid in overrides:
            ov = overrides[rid]
            disp = ov["disposition"].strip()
            ev = ov.get("evidence_for_disposition", "").strip()
            note = ov.get("note", "").strip()
            if not ev:
                ev = _default_evidence(chk, row, status, src, root)
            if not note:
                note = "explicit disposition override"
        else:
            kind = (mapping.get("kind") or "").strip()
            if kind == "historical":
                disp, note = "historical", "mapping marks the value historical"
            elif kind == "reference":
                disp, note = "reference", "mapping marks the token a reference"
            elif status == "literal":
                disp = "verified_literal"
                note = "mechanically matched literally"
                if _weak(row["token"]):
                    note += "; <=2 sig. figs, label anchored in the claim line"
            elif status == "rounded":
                disp = "verified_rounded"
                note = "mechanically matched within the rounding interval"
                if _weak(row["token"]):
                    note += "; <=2 sig. figs, label anchored in the claim line"
            else:
                cls = row["class"]
                if cls == "DESIGN":
                    disp, note = "definition_parameter", "design parameter/definition"
                elif cls == "ANALIT":
                    if BIB.search(line):
                        disp, note = "reference", "bibliographic entry (citation metadata)"
                    elif _is_reference(row, line):
                        disp, note = "reference", "section/table/notation reference"
                    else:
                        disp, note = "derived", "analytic/derived in-text value; not mechanically matched"
                elif cls == "UNIT":
                    disp, note = "derived", "unit-conversion value; not mechanically matched"
                elif cls == "EMPIR":
                    disp, note = "measured", "empirical value; not mechanically matched"
                elif cls == "REF":
                    disp, note = "reference", "reference/F-log token; not mechanically matched"
                else:
                    raise SystemExit(f"no disposition rule for {rid} ({cls}/{status})")
            ev = _default_evidence(chk, row, status, src, root)
        if disp not in ALLOWED:
            raise SystemExit(f"invalid disposition {disp!r} for row {rid}")
        out.append({
            "id": rid, "line": row["line"], "token": row["token"],
            "section": row["section"], "class": row["class"],
            "evidence": row["evidence"], "disposition": disp,
            "evidence_for_disposition": ev, "note": note,
        })
    # Preserve registry order.
    out.sort(key=lambda r: list(reg).index(r["id"]))
    return chk, results, out


def write_closure(root: Path, out_path: Path):
    chk, results, rows = build_rows(root)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=FIELDS, quoting=csv.QUOTE_MINIMAL)
        w.writeheader()
        w.writerows(rows)
    counts = Counter(r["disposition"] for r in rows)
    unresolved = sum(1 for r in rows if not r["disposition"]
                     or r["disposition"] in ("unresolved", "pending", "needs_label"))
    return {
        "rows": len(rows),
        "registry_rows": len(chk.rows),
        "dispositions": dict(counts),
        "unresolved": unresolved,
        "checker_status": dict(Counter(st for _, _, st, _ in results)),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--out", default="docs/audit/provenance-closure.csv")
    args = ap.parse_args()
    root = Path(args.root).resolve()
    out = root / args.out
    summary = write_closure(root, out)
    print("PROVENANCE_CLOSURE")
    for k in ("rows", "registry_rows", "unresolved"):
        print(k, summary[k])
    print("dispositions", dict(sorted(summary["dispositions"].items())))
    print("checker_status", dict(sorted(summary["checker_status"].items())))
    try:
        shown = out.relative_to(root)
    except ValueError:
        shown = out
    print("wrote", shown)
    expected = {"verified_literal", "verified_rounded", "derived", "measured",
                "definition_parameter", "reference", "estimate", "historical",
                "errata_p5"}
    missing = expected - set(summary["dispositions"])
    extra = set(summary["dispositions"]) - expected
    if summary["rows"] != 1286 or summary["unresolved"] != 0 or missing or extra:
        raise SystemExit(f"closure validation failed: rows={summary['rows']} "
                         f"unresolved={summary['unresolved']} missing={missing} extra={extra}")
    print("VALIDATION 1286 rows; 0 unresolved; all dispositions in allowed set")


if __name__ == "__main__":
    main()
