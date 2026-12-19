#!/usr/bin/env python3
"""Public provenance checker for the Diamond Framework claim registry.

Class A tool (unsealed). It verifies claims against committed outputs with
rounding intervals, declared unit/scale transformations, the F-log chain and
label anchors for short tokens. It does not prove that a root commits to the
real tensor; that is the data layer's fraud proof (gap A7).

Usage:
    python3 tools/provenance_check.py [--root .] [--out CSV]
    python3 tools/provenance_check.py --closure-out docs/audit/provenance-closure.csv
"""
from __future__ import annotations

import argparse
import csv
import glob
import math
import re
from collections import Counter, defaultdict
from pathlib import Path

# Explicit cross-reference exclusions used by the tokenizer.  A number that
# follows one of these labels is a section/table/equation reference, not a
# quantitative claim (e.g. "Section 5.4", "Table 3", "Eq. (2)").
CROSS_REF_EXCLUDED = ("Section", "Table", "Eq.", "Equation", "§",
                      "\\ref", "\\fref", "\\autoref", "\\cref")

TABLE_OUTPUT = {
    "tab:positivity": "sim_positivity_output.txt",
    "tab:mfpt": "mfpt_bound_explicit_output.txt",
    "tab:dt-convergence": "dt_convergence_output.txt",
    "tab:stationary-moments": "stationary_stats_output.txt",
    "tab:tensor-error": "tucker_analysis_output.txt",
    "tab:tensor-rank": "tucker_analysis_output.txt",
    "tab:zk-soundness": "soundness_zk_check_output.txt",
    "tab:primitive-gas": "benchmark_output_v2.txt",
    "tab:design-gas": "benchmark_output_v2.txt",
    "tab:fuji-gas": "read_fuji_gas_output.txt",
    "tab:per-pair": "asym_weights_output.txt",
    "tab:clique-spectra": "clique_spectra_output.txt",
    "tab:null-calibration": "calibration_modularity_output.txt",
    "tab:thresholds": "recalibrate_top_output.txt",
    "tab:power": "calibration_modularity_output.txt",
    "tab:utilities": "fee_specification_output.txt",
    "tab:fee-ir": "fee_specification_output.txt",
    "tab:equilibrium": "simulate_data_layer_v3_output.txt",
    "tab:bootstrap-models": "compare_reputation_models_output.txt",
    "tab:policy": "simulate_bootstrap_net_gain_output.txt",
    "tab:gas-eip": "benchmark_output_v2.txt",
}

NUM_RE = re.compile(
    r"[-+]?\d[\d,]*(?:\.\d+)?(?:[eE][-+]?\d+)?(?:\s?(?:k|K|M|B))?"
    r"(?:\s?[x×])?(?!\w)"
)


def parse_num(s: str):
    s = s.strip().replace(",", "")
    m = re.match(r"^([-+]?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)\s*([kKMB])?$", s)
    if not m:
        return None
    v = float(m.group(1))
    return v * {"k": 1e3, "K": 1e3, "M": 1e6, "B": 1}.get(m.group(2), 1)


def sig_figs(s: str):
    s = s.strip().replace(",", "")
    m = re.match(r"^[+-]?(\d+(?:\.\d+)?)(?:[eE][+-]?\d+)?", s)
    if not m:
        return None
    mant = m.group(1)
    if "." in mant:
        return max(1, len(mant.replace(".", "").lstrip("0")))
    return max(1, len(mant.lstrip("0").rstrip("0")))


def interval(v: float, hs: int):
    if v == 0 or not math.isfinite(v):
        return (v, v)
    h = 0.5 * 10 ** (math.floor(math.log10(abs(v))) - hs + 1)
    return (v - h, v + h)


def canon(x: str) -> str:
    return x.strip().replace(",", "").replace(" ", "").rstrip("%").lower()


def apply_transform(v: float, transform: str):
    t = (transform or "").strip()
    if not t:
        return v
    if t == "invert":
        return 1.0 / v if v else None
    if t.startswith("factor="):
        try:
            return v * float(t.split("=", 1)[1])
        except ValueError:
            return None
    return None


def token_parts(tok: str):
    m = re.match(r"^([0-9]+(?:[.,][0-9]+)?)(?:\s?(k|K|M|B))?$", tok.replace("{,}", ""))
    if not m:
        return None, None, None
    base_str = m.group(1).replace(",", ".")
    scale = {"k": 1e3, "K": 1e3, "M": 1e6, "B": 1}.get(m.group(2), 1)
    return float(base_str) * scale, base_str, m.group(2)


def is_cross_reference(text: str, match_start: int) -> bool:
    """True if a numeric token at match_start follows a cross-reference label."""
    prefix = text[max(0, match_start - 40):match_start]
    return any(re.search(re.escape(label) + r"\s*~?\s*$", prefix) for label in CROSS_REF_EXCLUDED)


class Checker:
    def __init__(self, root: Path):
        self.root = root
        self.paper = (root / "docs/paper/main.tex").read_text(encoding="utf-8").splitlines()
        self.flog = (root / "docs/audit/numerical-verification.md").read_text(encoding="utf-8").splitlines()
        self.rows = list(csv.DictReader((root / "docs/audit/claim-registry.csv").open(newline="", encoding="utf-8")))
        self.mapping = {}
        mf = root / "tools/provenance-map.csv"
        if mf.is_file():
            self.mapping = {r["id"]: r for r in csv.DictReader(mf.open(newline="", encoding="utf-8"))}
        self.outs = self._output_map()
        self.flog_sections = self._flog_sections()

    def _output_map(self):
        outs = {}
        for pat in ["verification/baseline_verified/*_output.txt",
                    "verification/**/*_output.txt", "src/zk/scripts/*_output.txt",
                    "integrations/avalanche/benchmark_output_v2.txt",
                    "integrations/avalanche/benchmark_output.txt"]:
            for f in glob.glob(str(self.root / pat), recursive=True):
                p = Path(f)
                stem = p.name.replace("_output.txt", "")
                if stem not in outs or "baseline_verified" in str(p):
                    outs[stem] = p
        return outs

    def _flog_sections(self):
        sec = {}
        for i, line in enumerate(self.flog, 1):
            m = re.match(r"### (F-\d+)", line)
            if m:
                sec[m.group(1)] = i
        ids = sorted(sec, key=sec.get)
        body = {}
        for idx, fid in enumerate(ids):
            a = sec[fid]
            b = sec[ids[idx + 1]] if idx + 1 < len(ids) else len(self.flog)
            body[fid] = "\n".join(self.flog[a - 1:b - 1])
        return body

    def _paths(self, row):
        m = self.mapping.get(row["id"], {})
        ev = m.get("evidence_override") or row["evidence"]
        paths = []
        for hit in re.finditer(r"([A-Za-z0-9_./-]+\.(?:txt|log|md|json))(?::(\d+))?", ev):
            paths.append((hit.group(1), int(hit.group(2)) if hit.group(2) else None))
        for hit in re.finditer(r"([A-Za-z0-9_./-]+\.(?:py|sol|rs))", ev):
            stem = Path(hit.group(1)).stem
            if stem in self.outs:
                paths.append((str(self.outs[stem]), None))
        for hit in re.finditer(r"(tab:[A-Za-z0-9_-]+)", ev):
            name = TABLE_OUTPUT.get(hit.group(1))
            if name:
                stem = name.replace("_output.txt", "")
                if stem in self.outs:
                    paths.append((str(self.outs[stem]), None))
        return paths

    def _candidates(self, paths):
        cands = []
        for path, ln in paths:
            p = self.root / path
            if not p.is_file():
                g = glob.glob(str(self.root / "**" / Path(path).name), recursive=True)
                p = Path(g[0]) if g else None
            if not p or not p.is_file():
                continue
            try:
                lines = p.read_text(encoding="utf-8", errors="replace").splitlines()
            except OSError:
                continue
            use = [(ln, lines[ln - 1])] if ln and 0 < ln <= len(lines) else list(enumerate(lines, 1))
            for n, line in use:
                for hit in NUM_RE.finditer(line):
                    raw = hit.group(0)
                    # Outputs write ratios as "16.1290x"; strip the
                    # multiplication marker before parsing/sig-figs.
                    clean = raw.rstrip("x×").strip()
                    v = parse_num(clean)
                    if v is not None:
                        cands.append((v, clean, f"{p}:{n}", line))
        return cands

    def _line_at(self, where: str) -> str:
        try:
            path, n = where.rsplit(":", 1)
            lines = (self.root / path).read_text(encoding="utf-8", errors="replace").splitlines()
            return lines[int(n) - 1]
        except Exception:
            return ""

    def _check(self, tok, line_text, candidates, weak: bool, label_anchor: str, keywords):
        base, base_s, _ = token_parts(tok)
        if base is None:
            return "uncheckable", None
        hs = sig_figs(base_s)
        tlo, thi = interval(base, hs)
        is_pct = "%" in line_text
        best = None
        anchored = not weak
        kw = [k.lower() for k in keywords if k]
        anchor = (label_anchor or "").lower()

        def label_hit(where: str, s: str) -> bool:
            ctx = (self._line_at(where) + " " + s).lower()
            return bool((anchor and anchor in ctx) or any(k in ctx for k in kw))

        for v, s, where, _line in candidates:
            for fac in ([1, 100] if is_pct else [1]):
                # The row-level transform is applied in run() before this call;
                # fac only handles a percent claim written as a fraction.
                val = v * fac
                ss = sig_figs(s)
                if ss is None:
                    continue
                slo, shi = interval(val, ss)
                if canon(s) == canon(tok):
                    if weak:
                        anchored = label_hit(where, s)
                    if anchored or not weak:
                        return "literal", where
                    best = "needs_label"
                elif slo >= tlo and shi <= thi:
                    if weak:
                        anchored = label_hit(where, s)
                    if anchored or not weak:
                        return "rounded", where
                    best = "needs_label"
                elif max(slo, tlo) < min(shi, thi):
                    if best in (None, "ambiguous", "no_match"):
                        best = "ambiguous"
                else:
                    if best is None:
                        best = "no_match"
        return best or "no_match", None

    def run(self):
        results = []
        for row in self.rows:
            m = self.mapping.get(row["id"], {})
            kind = (m.get("kind") or "").strip()
            # F-log rows index docs/audit/numerical-verification.md, not the
            # paper.  Using the paper line here breaks label anchoring and
            # cross-reference detection for the whole F-log chain.
            source_lines = (self.flog if row["section"].startswith("F-log ")
                            else self.paper)
            line_text = (source_lines[int(row["line"]) - 1]
                         if int(row["line"]) <= len(source_lines) else "")
            typ = "F-log" if row["section"].startswith("F-log ") else (
                "text" if row["evidence"].startswith("in-text") else "script")
            if kind in ("historical", "reference"):
                results.append((row, "mapped", kind, None))
                continue
            paths = self._paths(row)
            if not paths:
                results.append((row, typ, "uncheckable", None))
                continue
            cands = self._candidates(paths)
            if not cands:
                results.append((row, typ, "uncheckable", None))
                continue
            # apply row-level transform to candidate values
            transform = (m.get("transform") or "").strip()
            if transform:
                transformed = []
                for v, s, where, line in cands:
                    tv = apply_transform(v, transform)
                    if tv is not None:
                        transformed.append((tv, s, where, line))
                cands = transformed
            base, base_s, _ = token_parts(row["token"])
            weak = bool(base_s and sig_figs(base_s) is not None and sig_figs(base_s) <= 2)
            # Automatic label words come from the paper line, excluding common
            # prose words. An explicit mapping label_anchor takes precedence.
            stop = {"the", "and", "for", "with", "from", "that", "this", "are",
                    "table", "value", "section", "line", "not", "only", "each",
                    "must", "into", "than", "then", "when", "where", "which", "their"}
            keywords = [w for w in re.findall(r"[A-Za-z][A-Za-z0-9_*+\\-]{2,}", line_text)
                        if w.lower() not in stop]
            status, src = self._check(row["token"], line_text, cands, weak,
                                      m.get("label_anchor", ""), keywords)
            results.append((row, typ, status, src))
        return results

    def main_lines(self):
        table = set()
        inside = False
        for i, line in enumerate(self.paper, 1):
            if "\\begin{table}" in line:
                inside = True
            if inside:
                table.add(i)
            if "\\end{table}" in line:
                inside = False
        return set(range(38, 45)) | set(range(75, 87)) | table | set(range(1496, 1572))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--out", default=None, help="write main-set unverified dispositions CSV")
    ap.add_argument("--closure-out", default=None,
                    help="write the full 1,286-row disposition table and a closure summary")
    args = ap.parse_args()
    root = Path(args.root).resolve()
    chk = Checker(root)
    results = chk.run()
    print("COUNTS_BY_TYPE_STATUS")
    for typ in ("script", "F-log", "text", "mapped"):
        c = Counter(st for r, t, st, s in results if t == typ)
        print(typ, sum(c.values()), dict(c))
    print("ALL", dict(Counter(st for r, t, st, s in results)))
    # weak stratification
    weak = Counter()
    for r, t, st, s in results:
        base, base_s, _ = token_parts(r["token"])
        if base is None:
            continue
        hs = sig_figs(base_s) or 0
        if hs <= 2:
            weak[st] += 1
    print("WEAK_<=2_STATUS", dict(weak))
    # main set
    main = chk.main_lines()
    main_res = [(r, t, st, s) for r, t, st, s in results
                if int(r["line"]) in main and not r["section"].startswith("F-log ")]
    print("MAIN_SET", len(main_res), dict(Counter(st for r, t, st, s in main_res)))
    unverified = [(r, t, st, s) for r, t, st, s in main_res if st not in ("literal", "rounded")]
    print("MAIN_UNVERIFIED", len(unverified), dict(Counter(st for r, t, st, s in unverified)))
    print("COBERTURA_DE_REGISTRO", "literal+rounded =",
          sum(1 for r, t, st, s in results if st in ("literal", "rounded")),
          "/", len(results), "; pendientes de etiqueta =",
          sum(1 for r, t, st, s in results if st == "needs_label"))
    if args.out:
        out = Path(args.out)
        out.parent.mkdir(parents=True, exist_ok=True)
        with out.open("w", newline="", encoding="utf-8") as fh:
            w = csv.writer(fh)
            w.writerow(["id", "line", "token", "section", "status", "evidence", "note"])
            for r, t, st, s in unverified:
                m = chk.mapping.get(r["id"], {})
                w.writerow([r["id"], r["line"], r["token"], r["section"], st, r["evidence"], m.get("note", "")])
        print("wrote", out, len(unverified))
    if args.closure_out:
        from provenance_closure import write_closure
        cout = Path(args.closure_out)
        summary = write_closure(root, cout.resolve())
        print("PROVENANCE_CLOSURE")
        print("rows", summary["rows"], "registry_rows", summary["registry_rows"],
              "unresolved", summary["unresolved"])
        print("DISPOSITIONS", dict(sorted(summary["dispositions"].items())))
        try:
            shown = cout.resolve().relative_to(root)
        except ValueError:
            shown = cout
        print("wrote", shown)


if __name__ == "__main__":
    main()
