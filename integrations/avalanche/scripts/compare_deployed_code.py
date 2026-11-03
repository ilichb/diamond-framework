#!/usr/bin/env python3
"""Compara el runtime on-chain de un contrato con el que produce `forge`, sin metadatos.

Uso:

    cast code <ADDRESS> --block <BLOCK> --rpc-url "$FUJI_RPC_URL" > /tmp/code.txt
    python3 compare_deployed_code.py <out/.../Artifact.json> /tmp/code.txt

Exit 0 si la logica coincide; 1 si no. Pensado para el registro de procedencia del
verificador de Fuji (`scripts/fuji_20261024/`) y para cualquier rotacion futura
(T1-M3): responde "que fuente esta en cadena", no "que fuente dice el operador".

Que hace y por que:

  - Recorta el CBOR de metadatos que solc pone al final del runtime. Sus dos
    ultimos bytes son la longitud del bloque, asi que se lee de ahi y se quita en
    los dos lados. Comparar los metadatos enteros solo tiene sentido entre
    compilaciones identicas: incluyen los hashes de las fuentes y las rutas, que
    es informacion util (si coinciden, las fuentes y los settings coinciden), pero
    un desajuste ahi no es un desajuste de codigo.
  - Enmascara los `immutable`, que no viven en el artefacto: solc deja ceros en
    `deployedBytecode` y anota los offsets en `immutableReferences`, y los rellena
    el constructor al desplegar. Se comparan aparte, mostrando el valor on-chain,
    para que el relleno no se confunda con una diferencia de fuente. En
    `Groth16Verifier` el unico es `VERIFYING_KEY_DIGEST` (offset 590, 32 B).

Requiere el artefacto del commit que se quiere contrastar, compilado con el
`foundry.toml` de ese commit (solc 0.8.33, cancun, optimizer off), por ejemplo en
un worktree aparte para no tocar el arbol de trabajo.
"""
import json
import sys


def strip_meta(hexstr):
    raw = bytes.fromhex(hexstr[2:] if hexstr.startswith("0x") else hexstr)
    if len(raw) < 4:
        raise SystemExit(f"runtime demasiado corto: {len(raw)} bytes")
    mlen = int.from_bytes(raw[-2:], "big")
    if mlen + 2 > len(raw):
        raise SystemExit(f"longitud de metadatos imposible: {mlen} > {len(raw) - 2}")
    return raw[: len(raw) - mlen - 2], raw[len(raw) - mlen - 2 :]


def main():
    artifact, onchain_path = sys.argv[1], sys.argv[2]
    art = json.load(open(artifact))
    local, local_meta = strip_meta(art["deployedBytecode"]["object"])
    chain, chain_meta = strip_meta(open(onchain_path).read().strip())

    imm = [(r["start"], r["length"])
           for refs in art["deployedBytecode"].get("immutableReferences", {}).values()
           for r in refs]

    masked_local, masked_chain = bytearray(local), bytearray(chain)
    for start, length in imm:
        masked_local[start : start + length] = bytes(length)
        masked_chain[start : start + length] = bytes(length)

    print(f"artefacto      : {artifact}")
    print(f"local          : {len(local) + len(local_meta)} B  "
          f"(logica {len(local)} + meta {len(local_meta)})")
    print(f"on-chain       : {len(chain) + len(chain_meta)} B  "
          f"(logica {len(chain)} + meta {len(chain_meta)})")
    print(f"metadatos      : {'identicos' if local_meta == chain_meta else 'DISTINTOS'}")
    if local_meta != chain_meta:
        print(f"  local   : {local_meta.hex()}")
        print(f"  onchain : {chain_meta.hex()}")
    print(f"immutables     : {len(imm)} referencia(s) enmascarada(s)")
    for start, length in imm:
        zeroed = local[start : start + length] == bytes(length)
        print(f"  @{start}+{length}: on-chain 0x{chain[start : start + length].hex()}"
              f"{'  (artefacto en ceros)' if zeroed else ''}")

    if masked_local == masked_chain:
        print(f"LOGICA         : IDENTICA salvo immutables "
              f"({len(chain)} B, {len(chain) * 2} nibbles)")
        return 0

    print(f"LOGICA         : DISTINTA (local {len(local)} B, on-chain {len(chain)} B)")
    n = min(len(masked_local), len(masked_chain))
    for i in range(n):
        if masked_local[i] != masked_chain[i]:
            lo = max(0, i - 16)
            print(f"  primer byte distinto en offset {i} (0x{i:x})")
            print(f"    local   : ...{masked_local[lo : i + 16].hex()}")
            print(f"    onchain : ...{masked_chain[lo : i + 16].hex()}")
            break
    else:
        print(f"  prefijo comun de {n} B; difiere solo la longitud")
    return 1


if __name__ == "__main__":
    sys.exit(main())
