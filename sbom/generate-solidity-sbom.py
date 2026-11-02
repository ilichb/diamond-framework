#!/usr/bin/env python3
"""Emite el SBOM CycloneDX del proyecto Foundry de `integrations/avalanche/`.

Por qué existe este script y no una herramienta: `cdxgen` no cubre Solidity y
`forge` no tiene un comando SBOM. Un SBOM escrito a mano en un documento envejece
en la primera compilación; uno generado desde el árbol, no. Esto es lo segundo:
lee `foundry.toml`, recorre `contracts/`, calcula sha256 de cada fuente y escribe
JSON CycloneDX 1.5.

Lo que el resultado dice, y es lo interesante: **`contracts/` no tiene
dependencias de terceros**. Los `import` son todos relativos al propio proyecto;
la única librería externa (`forge-std`) la usan `test/` y `scripts/`, y va
listada aparte como dependencia de desarrollo con su versión leída de
`benchmarks/lib/forge-std/package.json`.

Uso:  python3 sbom/generate-solidity-sbom.py > sbom/solidity.cdx.json
"""

from __future__ import annotations

import hashlib
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PROJECT = ROOT / "integrations" / "avalanche"
CONTRACTS = PROJECT / "contracts"
FORGE_STD = PROJECT / "benchmarks" / "lib" / "forge-std"

CX = "http://cyclonedx.org/schema/bom-1.5.schema.json"


def sha256(path: pathlib.Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def solc_version() -> str:
    text = (PROJECT / "foundry.toml").read_text(encoding="utf-8")
    match = re.search(r'^\s*solc\s*=\s*"([^"]+)"', text, re.MULTILINE)
    if not match:
        raise SystemExit('foundry.toml: no se encontró `solc = "..."`')
    return match.group(1)


def git_commit() -> str:
    try:
        return subprocess.run(
            ["git", "-C", str(ROOT), "rev-parse", "HEAD"],
            check=True,
            capture_output=True,
            text=True,
        ).stdout.strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        return "unknown"


def forge_std() -> dict | None:
    manifest = FORGE_STD / "package.json"
    if not manifest.is_file():
        return None
    version = json.loads(manifest.read_text(encoding="utf-8")).get("version", "")
    if not version:
        return None
    return {
        "type": "library",
        "bom-ref": f"pkg:generic/forge-std@{version}",
        "name": "forge-std",
        "version": version,
        "scope": "excluded",  # test/scripts only: no entra en el bytecode desplegado
        "description": (
            "Vendorizado en integrations/avalanche/benchmarks/lib/forge-std y "
            "remapeado en foundry.toml; `contracts/` no lo importa."
        ),
        "hashes": [{"alg": "SHA-256", "content": sha256(manifest)}],
        "properties": [
            {"name": "avip:path", "value": "integrations/avalanche/benchmarks/lib/forge-std"},
            {"name": "avip:used-by", "value": "test/, scripts/"},
        ],
    }


def sources() -> list[dict]:
    components = []
    for path in sorted(CONTRACTS.rglob("*.sol")):
        rel = path.relative_to(ROOT).as_posix()
        name = path.relative_to(CONTRACTS).as_posix()
        components.append(
            {
                "type": "file",
                "bom-ref": f"file:{rel}",
                "name": name,
                "hashes": [{"alg": "SHA-256", "content": sha256(path)}],
                "properties": [{"name": "avip:path", "value": rel}],
            }
        )
    return components


def external_imports() -> list[str]:
    """Imports no relativos: si aparece alguno, el SBOM está incompleto."""
    foreign = set()
    for path in sorted(CONTRACTS.rglob("*.sol")):
        for line in path.read_text(encoding="utf-8").splitlines():
            match = re.match(r"\s*import\s+.*?[\"']([^\"']+)[\"']", line)
            if not match:
                continue
            target = match.group(1)
            if not target.startswith("."):
                foreign.add(target)
    return sorted(foreign)

def main() -> int:
    foreign = external_imports()
    if foreign:
        print(
            "generate-solidity-sbom: hay imports no relativos en contracts/: "
            + ", ".join(foreign)
            + " — el SBOM debe listarlos antes de emitirse",
            file=sys.stderr,
        )
        return 1

    commit = git_commit()
    components = sources()
    std = forge_std()
    if std:
        components.append(std)

    timestamp = subprocess.run(
        ["date", "-u", "+%Y-%m-%dT%H:%M:%SZ"], check=True, capture_output=True, text=True
    ).stdout.strip()

    bom = {
        "bomFormat": "CycloneDX",
        "specVersion": "1.5",
        "$schema": CX,
        "version": 1,
        "metadata": {
            "timestamp": timestamp,
            "tools": [
                {"vendor": "Nomic Foundation", "name": "solc", "version": solc_version()}
            ],
            "component": {
                "type": "application",
                "bom-ref": f"pkg:generic/diamond-framework@{commit}",
                "name": "diamond-framework (integrations/avalanche)",
                "version": commit,
                "properties": [
                    {"name": "avip:project", "value": "integrations/avalanche"},
                    {"name": "avip:solidity", "value": solc_version()},
                    {"name": "avip:third-party-runtime-dependencies", "value": "0"},
                ],
            },
        },
        "components": components,
        "dependencies": [
            {
                "ref": f"pkg:generic/diamond-framework@{commit}",
                "dependsOn": [component["bom-ref"] for component in components],
            }
        ],
    }
    json.dump(bom, sys.stdout, indent=2, ensure_ascii=False)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
