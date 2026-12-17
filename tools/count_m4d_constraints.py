#!/usr/bin/env python3
"""Reproduce the M4d constraint count and write a committed evidence file.

PREPARED, NOT RUN.  Run only after Ilich authorizes:
    python3 tools/count_m4d_constraints.py

The M4d fixture emitter writes its deterministic Solidity fixture and prints
`constraints : N` to stderr.  This script snapshots the fixture hash before and
after the run and fails if the emitted fixture changes.
"""
from __future__ import annotations
import argparse, datetime, hashlib, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "integrations/avalanche/test/fixtures/M4dGroth16Fixtures.sol"


def sha(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out-dir", default="docs/audit/evidence")
    args = ap.parse_args()
    before = sha(FIXTURE)
    build = subprocess.run(["cargo", "build", "--release", "--bin", "m4d-fixture"],
                           cwd=ROOT / "src/zk", text=True, capture_output=True)
    if build.returncode != 0:
        print(build.stdout + build.stderr, file=sys.stderr)
        return 1
    p = subprocess.run([str(ROOT / "src/zk/target/release/m4d-fixture")],
                       cwd=ROOT / "src/zk", text=True, capture_output=True, timeout=600)
    if p.returncode != 0:
        print(p.stderr, file=sys.stderr)
        return 1
    m = re.search(r"constraints\s*:\s*(\d+)", p.stderr)
    if not m:
        print("no constraints line in stderr:\n" + p.stderr[-1200:], file=sys.stderr)
        return 1
    after = sha(FIXTURE)
    out = ROOT / args.out_dir
    out.mkdir(parents=True, exist_ok=True)
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    md = out / f"{stamp}-m4d-constraints.md"
    md.write_text(
        "# M4d constraint count (installed admission circuit)\n\n"
        f"**Constraints:** {m.group(1)}. **Command:** `src/zk/target/release/m4d-fixture` "
        "(stderr capture).\n\n"
        f"- fixture before: `{before}`\n- fixture after:  `{after}`\n"
        f"- fixture unchanged: **{before == after}**\n\n"
        "Source: the emitter in `src/zk/src/m4d_fixture.rs` prints the circuit cost; "
        "this is the count of the circuit installed by the registry, not V3's 94,438.\n\n"
        "```text\n" + "\n".join(line for line in p.stderr.splitlines()
                                if "constraints" in line or "setup / prove" in line) + "\n```\n",
        encoding="utf-8",
    )
    print("constraints", m.group(1))
    print("fixture unchanged", before == after)
    print("wrote", md)
    return 0 if before == after else 1


if __name__ == "__main__":
    raise SystemExit(main())
