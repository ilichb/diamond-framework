#!/usr/bin/env python3
"""deposit_check.py — contrasta los depósitos de Zenodo con los metadatos del repo.

No forma parte de la suite numerada de 38 scripts: es un diagnóstico de carril
libre. Lee la red y no escribe ningún fichero del repositorio.

Comprueba, para el registro de la versión de `CITATION.cff`:
  * versión y DOI contra `CITATION.cff` y `.zenodo.json`;
  * md5 de los ficheros depositados contra las copias locales;
  * relaciones de `.zenodo.json` contra `metadata.related_identifiers`;
  * relaciones autorreferentes (`isContinuedBy`/`isIdenticalTo` al propio DOI).

Y para el registro anterior (v0.2.3):
  * que exista `isCorrectedBy` o `isObsoletedBy` -> DOI actual (Zenodo no
    soporta `isCorrectedBy`; no `isSupplementedBy` -> URL);
  * md5 del PDF histórico (v0.2.3).

Uso:
    python3 verification/deposit_check.py

Salida: una línea PASS/FAIL por comprobación, SUMMARY y exit 1 si hay FAIL.
"""

from __future__ import annotations

import hashlib
import json
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ZENODO = "https://zenodo.org/api/records/"
UA = "diamond-framework-deposit-check/1.0"
PREVIOUS_ID = 23931553
PREVIOUS_DOI = "10.5281/zenodo.23931553"

LOCAL_FILES = {
    "main.tex": ROOT / "docs/paper/main.tex",
    "diamond-framework-2026-12-18.pdf": ROOT / "docs/paper/releases/diamond-framework-2026-12-18.pdf",
    "diamond-framework-2026-10-29.pdf": ROOT / "docs/paper/releases/diamond-framework-2026-10-29.pdf",
    "diamond-framework-2026-10-25.pdf": ROOT / "docs/paper/releases/diamond-framework-2026-10-25.pdf",
}


class Report:
    def __init__(self) -> None:
        self.rows: list[tuple[bool, str, str]] = []

    def check(self, ok: bool, label: str, detail: str = "") -> None:
        self.rows.append((ok, label, detail))
        print(f"{'PASS' if ok else 'FAIL'}  {label}" + (f"  [{detail}]" if detail else ""))

    def skip(self, label: str, detail: str = "") -> None:
        print(f"SKIP  {label}" + (f"  [{detail}]" if detail else ""))

    def summary(self) -> int:
        passed = sum(1 for ok, _, _ in self.rows if ok)
        failed = len(self.rows) - passed
        print(f"SUMMARY PASS={passed} FAIL={failed}")
        return 0 if failed == 0 else 1


def fetch(record_id: int) -> dict:
    req = urllib.request.Request(
        f"{ZENODO}{record_id}",
        headers={"User-Agent": UA, "Accept": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=30) as response:
        return json.load(response)


def md5(path: Path) -> str:
    digest = hashlib.md5()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def norm_doi(value: str) -> str:
    value = (value or "").strip()
    value = re.sub(r"^https?://(dx\.)?doi\.org/", "", value, flags=re.I)
    return value.rstrip(".")


def norm_rel(value: str) -> str:
    return re.sub(r"[^a-z]", "", (value or "").lower())


def load_meta() -> tuple[str, str, dict]:
    citation = (ROOT / "CITATION.cff").read_text(encoding="utf-8")
    version_match = re.search(r'^version:\s*"?([^"\s]+)', citation, re.M)
    dois = re.findall(r'value:\s*"(10\.5281/zenodo\.\d+)"', citation)
    if not version_match or not dois:
        raise SystemExit("deposit_check: CITATION.cff sin version o identifiers DOI")
    version = version_match.group(1)
    doi = norm_doi(dois[0])
    zenodo = json.loads((ROOT / ".zenodo.json").read_text(encoding="utf-8"))
    return version, doi, zenodo


def check_files(record: dict, report: Report, *, historical: bool = False) -> None:
    for entry in record.get("files", []):
        key = entry.get("key", "")
        checksum = entry.get("checksum", "")
        if not checksum.startswith("md5:"):
            report.skip(f"md5 {key}", f"checksum no md5: {checksum}")
            continue
        expected = checksum.split(":", 1)[1]
        local = LOCAL_FILES.get(key)
        if local is None or not local.is_file():
            report.skip(f"md5 {key}", "sin copia local")
            continue
        if historical and key == "main.tex":
            report.skip("md5 main.tex (previous version)", "main.tex actual es v0.3.0; no comparable")
            continue
        actual = md5(local)
        report.check(
            actual == expected,
            f"md5 {key}",
            f"zenodo={expected[:12]}… local={actual[:12]}…",
        )


def check_relations(record: dict, report: Report, expected: list[dict], current_doi: str) -> None:
    metadata = record.get("metadata", {})
    actual = metadata.get("related_identifiers", [])
    actual_pairs = {(norm_rel(r.get("relation")), norm_doi(r.get("identifier"))) for r in actual}

    for relation in expected:
        rel = norm_rel(relation.get("relation"))
        ident = norm_doi(relation.get("identifier"))
        if rel == "isversionof":
            concept = norm_doi(record.get("conceptdoi", ""))
            report.check(
                concept == ident,
                f"relacion {rel} -> {ident} (via conceptdoi)",
                f"conceptdoi={concept}",
            )
            continue
        report.check(
            (rel, ident) in actual_pairs,
            f"relacion {rel} -> {ident}",
            "falta en Zenodo" if (rel, ident) not in actual_pairs else "",
        )

    self_refs = [
        (norm_rel(relation.get("relation")), norm_doi(relation.get("identifier")))
        for relation in actual
        if norm_rel(relation.get("relation")) in {"iscontinuedby", "isidenticalto"}
        and norm_doi(relation.get("identifier")) == current_doi
    ]
    report.check(
        not self_refs,
        "sin relaciones autorreferentes",
        "ninguna" if not self_refs else "; ".join(f"{rel}->{ident}" for rel, ident in self_refs),
    )


def previous_actions(record: dict, current_doi: str, report: Report) -> None:
    metadata = record.get("metadata", {})
    actual = metadata.get("related_identifiers", [])
    corrected = any(
        norm_rel(r.get("relation")) in {"iscorrectedby", "isobsoletedby"}
        and norm_doi(r.get("identifier")) == current_doi
        for r in actual
    )
    summary = ", ".join(f"{r.get('relation')}->{r.get('identifier')}" for r in actual)
    report.check(
        corrected,
        f"v0.2.2 isCorrectedBy/isObsoletedBy -> {current_doi}",
        f"actual: {summary}",
    )


def main() -> int:
    report = Report()
    try:
        version, doi, zenodo = load_meta()
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL  metadatos locales: {exc}")
        return 1

    record_id = int(doi.rsplit(".", 1)[-1])
    print(f"deposit_check: version={version} doi={doi} record={record_id}")

    try:
        record = fetch(record_id)
        previous = fetch(PREVIOUS_ID)
    except (urllib.error.URLError, TimeoutError, ValueError) as exc:
        print(f"FAIL  API Zenodo: {exc}")
        return 1

    metadata = record.get("metadata", {})
    report.check(
        metadata.get("version") == version == zenodo.get("version"),
        "version CITATION = Zenodo.json = registro",
        f"{version} / {metadata.get('version')} / {zenodo.get('version')}",
    )
    report.check(
        norm_doi(metadata.get("doi")) == doi,
        "DOI CITATION = registro",
        f"{doi} / {metadata.get('doi')}",
    )

    check_files(record, report)
    check_relations(record, report, zenodo.get("related_identifiers", []), doi)

    previous_meta = previous.get("metadata", {})
    report.check(
        norm_doi(previous_meta.get("doi")) == PREVIOUS_DOI,
        "DOI v0.2.2",
        f"{previous_meta.get('doi')}",
    )
    check_files(previous, report, historical=True)
    previous_actions(previous, doi, report)

    if any(not ok for ok, _, _ in report.rows):
        print("\nAcciones en la web de Zenodo (no hay API de edicion para un registro publicado):")
        print(f"  1. {record_id}: Edit -> Related works -> quitar la fila que apunta a su propio DOI.")
        print(f"  2. {record_id}: anadir References -> {PREVIOUS_DOI} (scheme DOI).")
        print(f"  3. {PREVIOUS_ID}: Related works -> Is obsoleted by -> {doi} (Zenodo no ofrece Is corrected by).")

    return report.summary()


if __name__ == "__main__":
    sys.exit(main())
