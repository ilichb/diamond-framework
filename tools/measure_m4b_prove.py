#!/usr/bin/env python3
"""Repeat the M4b proving-time measurement (V3 variant) with full environment.

Executed 2026-12-17 (5 runs): evidence is
docs/audit/evidence/2026-12-17-m4b-prove.{md,csv} and the per-run stderr files.
Re-run with:
    python3 tools/measure_m4b_prove.py --runs 5

It builds `m4b-report` once, runs it N times, captures stdout/stderr separately,
parses the `timings — V3` block, and writes:
  docs/audit/evidence/<date>-m4b-prove.csv
  docs/audit/evidence/<date>-m4b-prove.md
No committed/sealed file is written (m4b_output.txt is left untouched).
"""
from __future__ import annotations
import argparse, csv, datetime, re, statistics, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def sh(cmd):
    try:
        return subprocess.check_output(cmd, cwd=ROOT, text=True, stderr=subprocess.STDOUT).strip()
    except Exception as exc:  # noqa: BLE001
        return f"<unavailable: {exc}>"


def env_block():
    os_release = ""
    try:
        os_release = (Path("/etc/os-release").read_text(errors="replace")).strip()
    except OSError:
        pass
    return {
        "utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "hostname": sh(["hostname"]),
        "uname": sh(["uname", "-srmo"]),
        "lscpu": sh(["lscpu"]),
        "mem": sh(["free", "-h"]),
        "nproc": sh(["nproc"]),
        "os_release": os_release,
        "rustc": sh(["rustc", "--version"]),
        "cargo": sh(["cargo", "--version"]),
        "git_head": sh(["git", "rev-parse", "HEAD"]),
        "git_branch": sh(["git", "branch", "--show-current"]),
        "git_status": sh(["git", "status", "--short"]),
    }


def sec(value: str, unit: str) -> float:
    x = float(value)
    return x if unit == "s" else x / 1000.0


def parse_timings(stderr: str):
    # V3 block: "timings — V3 ..." then "setup / prove / verify : 6.6s / 3.9s / 1.3ms"
    m = re.search(r"timings — V3[^\n]*\n\s*setup / prove / verify\s*:\s*"
                  r"([0-9.]+)(ms|s)\s*/\s*([0-9.]+)(ms|s)\s*/\s*([0-9.]+)(ms|s)", stderr)
    if not m:
        return None
    return {
        "setup_s": sec(m.group(1), m.group(2)),
        "prove_s": sec(m.group(3), m.group(4)),
        "verify_s": sec(m.group(5), m.group(6)),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=5)
    ap.add_argument("--out-dir", default="docs/audit/evidence")
    args = ap.parse_args()
    if args.runs < 5:
        print("refusing fewer than 5 runs; the protocol asks >=5", file=sys.stderr)
        return 2
    env = env_block()
    if env["git_status"]:
        print("WARNING: working tree is not clean:\n" + env["git_status"], file=sys.stderr)
    build = subprocess.run(["cargo", "build", "--release", "--bin", "m4b-report"],
                           cwd=ROOT / "src/zk", text=True, capture_output=True)
    if build.returncode != 0:
        print(build.stdout + build.stderr, file=sys.stderr)
        return 1
    binary = ROOT / "src/zk/target/release/m4b-report"
    rows = []
    for i in range(1, args.runs + 1):
        p = subprocess.run([str(binary)], cwd=ROOT / "src/zk", text=True,
                           capture_output=True, timeout=1800)
        if p.returncode != 0:
            print(f"run {i} failed:\n{p.stderr}", file=sys.stderr)
            return 1
        t = parse_timings(p.stderr)
        if not t:
            print(f"run {i}: could not parse timings; stderr tail:\n{p.stderr[-800:]}", file=sys.stderr)
            return 1
        rows.append({"run": i, **t, "stderr": p.stderr})
        print(f"run {i}: setup={t['setup_s']:.3f}s prove={t['prove_s']:.3f}s verify={t['verify_s']*1000:.3f}ms")
    out = ROOT / args.out_dir
    out.mkdir(parents=True, exist_ok=True)
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    csvp = out / f"{stamp}-m4b-prove.csv"
    with csvp.open("w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=["run", "setup_s", "prove_s", "verify_s"])
        w.writeheader()
        for r in rows:
            w.writerow({k: r[k] for k in ("run", "setup_s", "prove_s", "verify_s")})
    prove = [r["prove_s"] for r in rows]
    for r in rows:
        (out / f"{stamp}-m4b-prove-run{r['run']}.stderr.txt").write_text(r["stderr"], encoding="utf-8")
    md = out / f"{stamp}-m4b-prove.md"
    md.write_text(
        "# M4b proving-time measurement (V3)\n\n"
        f"**Runs:** {len(rows)}. **Command:** `src/zk/target/release/m4b-report` "
        "(stdout/stderr separated). **Not part of the pinned table.**\n\n"
        f"- prove: median **{statistics.median(prove):.3f} s**, range "
        f"**{min(prove):.3f}–{max(prove):.3f} s**\n"
        f"- setup: median {statistics.median([r['setup_s'] for r in rows]):.3f} s\n"
        f"- verify: median {statistics.median([r['verify_s'] for r in rows])*1000:.3f} ms\n\n"
        "## Environment\n\n```text\n" + "\n".join(f"{k}: {v}" for k, v in env.items()) + "\n```\n\n"
        "## Runs\n\n```text\n" + "\n".join(f"run {r['run']}: {r['prove_s']:.3f}s" for r in rows) +
        "\n```\n\nRaw stderr per run: `" + f"{stamp}-m4b-prove-runN.stderr.txt" + "` in this directory.\n",
        encoding="utf-8",
    )
    print("wrote", csvp, md)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
