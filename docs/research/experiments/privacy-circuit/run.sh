#!/usr/bin/env bash
# Rebuild the isolated privacy prototype from a temporary copy of src/zk and
# src/datalayer. It never edits the repository's src/.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "${HERE}/../../../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
mkdir -p "${TMP}/zk" "${TMP}/datalayer"
tar -C "${REPO}/src/zk" --exclude=target --exclude=out --exclude=cache -cf - . | tar -C "${TMP}/zk" -xf -
tar -C "${REPO}/src/datalayer" --exclude=target --exclude=out --exclude=cache -cf - . | tar -C "${TMP}/datalayer" -xf -
cp "${HERE}/overlay/src/privacy.rs" "${TMP}/zk/src/privacy.rs"
mkdir -p "${TMP}/zk/src/bin"
cp "${HERE}/overlay/src/bin/privacy_report.rs" "${TMP}/zk/src/bin/privacy_report.rs"
cp "${HERE}/overlay/src/lib.rs" "${TMP}/zk/src/lib.rs"
cd "${TMP}/zk"
cargo run --release --offline --bin privacy_report
