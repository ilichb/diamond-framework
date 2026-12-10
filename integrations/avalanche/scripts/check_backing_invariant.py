#!/usr/bin/env python3
"""Run the concrete backing regression and fail closed if it did not pass."""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEST = "test_backingHoldsAfterEveryAction"
CONTRACT = "AVIPInvariants"


def main() -> int:
    if not (ROOT / "benchmarks" / "lib" / "forge-std").exists():
        subprocess.run(["./scripts/bootstrap-forge-std.sh"], cwd=ROOT, check=True)
    proc = subprocess.run(
        ["forge", "test", "--match-contract", CONTRACT, "--match-test", TEST],
        cwd=ROOT,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
    )
    sys.stdout.write(proc.stdout)
    if proc.returncode != 0:
        print(f"FAIL: forge test exited {proc.returncode}", file=sys.stderr)
        return 1
    if f"[PASS] {TEST}" not in proc.stdout:
        print(f"FAIL: no [PASS] line for {TEST}", file=sys.stderr)
        return 1
    print(f"OK: {TEST} passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
