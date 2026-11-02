# SBOM (CycloneDX) de las tres capas

`R6-35` (rec. #12 del informe de 2026-11-02). Tres capas, tres generadores,
ninguno escrito a mano: lo que hay aquí se puede volver a producir con los
comandos de §2 y el resultado debe coincidir salvo en `metadata.timestamp`.

| Fichero | Capa | Herramienta | Spec CycloneDX |
|---|---|---|---|
| `python.cdx.json` | suite de verificación (`numpy`, `scipy` del lock) | `cyclonedx-py requirements` 7.6.0 | 1.6 |
| `avip_datalayer.cdx.json` | `src/datalayer` (Rust) | `cargo-cyclonedx` | 1.3 |
| `avip_reputation.cdx.json` | `src/reputation` (Rust) | `cargo-cyclonedx` | 1.3 |
| `avip_rmt_detector.cdx.json` | `src/rmt` (Rust) | `cargo-cyclonedx` | 1.3 |
| `avip_zk_prover.cdx.json` | `src/zk` (Rust) | `cargo-cyclonedx` | 1.3 |
| `solidity.cdx.json` | `integrations/avalanche/contracts` | `generate-solidity-sbom.py` (este repo) | 1.5 |

Las versiones de spec **no** están unificadas a propósito: cada fichero es la
salida nativa de su herramienta. Reescribirlos a una sola versión sería editar a
mano un artefacto generado, que es exactamente lo que un SBOM no debe tener.

## 1. Lo que el SBOM de Solidity dice, que es lo interesante

**Cero dependencias de terceros en `contracts/`.** Los 20 `import` del proyecto
son relativos; `ITeleporterReceiver` es una interfaz local, no el paquete de
Avalanche. La única librería externa es `forge-std` **1.16.2**, vendorizada en
`integrations/avalanche/benchmarks/lib/forge-std` y usada **sólo** por `test/` y
`scripts/` — por eso va con `"scope": "excluded"`: no entra en el bytecode que se
despliega. El script **falla** si algún día aparece un `import` no relativo en
`contracts/`, para que el SBOM no se quede corto en silencio.

## 2. Cómo se regenera

```bash
# Python (las dos dependencias del lock, con sus hashes)
pip install cyclonedx-bom==7.6.0
cyclonedx-py requirements verification/requirements.lock --output-file sbom/python.cdx.json

# Rust (una vez por crate; escribe <crate>.cdx.json en el directorio del crate)
cargo install cargo-cyclonedx --locked
for c in datalayer reputation rmt zk; do (cd src/$c && cargo cyclonedx cyclonedx -f json -q); done
mv src/datalayer/avip_datalayer.cdx.json src/reputation/avip_reputation.cdx.json \
   src/rmt/avip_rmt_detector.cdx.json src/zk/avip_zk_prover.cdx.json sbom/

# Solidity
python3 sbom/generate-solidity-sbom.py > sbom/solidity.cdx.json
```

## 3. Límites conocidos

- **El SBOM de Rust no incluye `src/zk/build.rs`-side tooling** (circom, snarkjs):
  no son dependencias del crate, son el pipeline que produce las claves. El pin
  de esos binarios está en `docs/architecture/implementation-plan.md` y en el
  ancla, no aquí.
- **`forge-std` no tiene metadatos de git** en este árbol (vendorizado sin
  `.git`), así que su identidad es la versión de su `package.json` (1.16.2) más
  el sha256 de ese fichero. No hay commit que citar.
- **Ningún SBOM está firmado.** Un SBOM sin firma dice qué contiene el árbol; no
  dice quién lo construyó. Eso es `R6-11`/`R6-32` (firma y verificación de
  artefactos), que sigue abierto.
