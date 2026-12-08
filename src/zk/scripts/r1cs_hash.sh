#!/usr/bin/env bash
# Print the canonical M4d R1CS hash and the commit that last touched src/zk.
set -euo pipefail
cd "$(dirname "$0")/.."

COMMIT="$(git log -1 --format=%H -- src ':(exclude)src/r1cs_hash.rs')"
cargo run --release --quiet --bin r1cs-hash
printf 'src_zk_circuit_commit=%s\n' "${COMMIT}"
