#!/usr/bin/env bash
# Reproducible local/CI bootstrap for the Foundry dependency.
#
# forge-std is deliberately not a git submodule: `benchmarks/.gitignore:1`
# ignores `benchmarks/lib/`, and `integrations/avalanche/foundry.toml` remaps
# `forge-std/` to that directory. This script fetches the pinned tag and checks
# its SHA, so a clean checkout can build without copying a dependency manually.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/benchmarks/lib/forge-std"
PIN="v1.16.2"
SHA="bf647bd6046f2f7da30d0c2bf435e5c76a780c1b"

if [ -d "$DEST/.git" ]; then
  actual="$(git -C "$DEST" rev-parse HEAD)"
  if [ "$actual" != "$SHA" ]; then
    echo "FAIL: $DEST is at $actual, expected $SHA" >&2
    exit 1
  fi
  echo "forge-std already pinned at $SHA"
  exit 0
fi

if [ -e "$DEST" ]; then
  echo "FAIL: $DEST exists but is not a git checkout; remove it or move it aside" >&2
  exit 1
fi

mkdir -p "$(dirname "$DEST")"
git clone --quiet --depth 1 --branch "$PIN" \
  https://github.com/foundry-rs/forge-std "$DEST"
actual="$(git -C "$DEST" rev-parse HEAD)"
if [ "$actual" != "$SHA" ]; then
  echo "FAIL: cloned $actual, expected $SHA" >&2
  exit 1
fi
echo "forge-std $PIN pinned at $SHA"
