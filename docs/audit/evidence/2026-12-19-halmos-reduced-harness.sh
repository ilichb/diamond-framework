#!/usr/bin/env bash
# Reproduce the one-actor Halmos abstraction in a temporary copy.
# Usage: bash docs/audit/evidence/2026-12-19-halmos-reduced-harness.sh [extra halmos args]
# Environment: DEPTH (default 2), SOLVER (default z3), THREADS (optional)
set -euo pipefail
ROOT="$(git rev-parse --show-toplevel)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cp -a "$ROOT/integrations/avalanche" "$TMP/avalanche"
python3 - "$TMP/avalanche/test/invariant/AVIPInvariants.t.sol" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
s = p.read_text()
s = s.replace('for (uint256 i = 0; i < 5; i++) {', 'for (uint256 i = 0; i < 1; i++) {')
s = s.replace('address a = makeAddr(string.concat("actor", vm.toString(i)));',
              'address a = address(uint160(0x1000 + i));')
p.write_text(s)
PY
rm -f "$TMP/avalanche/out/AVIPInvariants.t.sol/AVIPInvariants.json"
cd "$TMP/avalanche"
ARGS=(--contract AVIPInvariantsKeep --function invariant_everyValidatorIsBacked \
      --invariant-depth "${DEPTH:-2}" --loop 1 --solver "${SOLVER:-z3}")
if [ -n "${THREADS:-}" ]; then ARGS+=(--solver-threads "$THREADS"); fi
exec halmos "${ARGS[@]}" "$@"
