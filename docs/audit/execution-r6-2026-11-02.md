# Ejecución de las filas clase `A` — 2026-11-02

Registro de lo que se ejecutó, en el orden pedido, con el comando y el resultado
al lado. Este documento es la evidencia de `§3.9` de
`docs/audit/open-items.md`; si algo de aquí no está en la tabla, no se hizo.

## 0. Dónde se corrió

| Dato | Valor |
|---|---|
| Rama | `research/audit-r6-2026-11-02` |
| Base | `8020fde` — **es la punta de `wip/v0.2.3`**, no de `main` |
| `git merge-base HEAD main` | `f9745a6` (= `main`): la rama **no** cuelga de `main` |
| `git merge-base HEAD wip/v0.2.3` | `8020fde` (= `wip/v0.2.3`): cuelga de la rama de release |
| Commits | `09ff377` (registro `R6-`, ya existía) + `e50ea0b` (este trabajo) |
| Remoto | **nada empujado**: `git ls-remote --heads origin` no lista esta rama y no tiene upstream |

**Consecuencia, y es la parte que importa:** esta rama se fusiona **después** del
tag de `v0.2.3`, nunca antes. Todo lo que hay aquí es aditivo y no toca el ancla,
pero `main` no tiene todavía `R-17`/`R-18`; fusionar antes del tag metería dos
sellos a la vez y el `merge-base` dejaría de ser una respuesta.

## 1. Lo que se ejecutó, en orden

| # | Paso | Comando | Resultado | Evidencia |
|---|---|---|---|---|
| 1 | `R6-30` CI Foundry | `forge fmt --check` · `forge build` · `forge test` · `forge lint` en `integrations/avalanche` | fmt OK, build OK, **316 passed / 0 failed / 1 skipped** (13 suites), lint con 4 notas `unsafe-cheatcode` y RC 0 | `.github/workflows/ci-foundry.yml` |
| 2 | `R6-30` CI Rust | por crate: `cargo fmt --all --check` · `cargo clippy --locked --all-targets -- -D warnings` · `cargo test --locked` | datalayer 40, reputation 53, rmt 36, zk 50 → **179 tests, 0 fallos**, clippy sin warnings | `.github/workflows/ci-rust.yml` |
| 3 | `R6-37` Slither | `slither . --filter-paths 'test\|scripts\|benchmarks'` | **53 hallazgos**, 20 contratos, 102 detectores; exit 255 (esperado: `fail_on=PEDANTIC` por defecto en 0.11.6) | `docs/audit/static-analysis-findings.md` |
| 4 | `R6-37` Aderyn | binario precompilado v0.3.4 | **bloqueado**: exige glibc 2.39 y esta máquina tiene 2.35; el job de CI lo corre en 24.04 con sha256 fijado | §3 de `static-analysis-findings.md` |
| 5 | `R6-13`/`R6-31` lock | `pip install --require-hashes -r verification/requirements.lock` en venv limpio | instala numpy 2.2.6 + scipy 1.15.3, RC 0 | `verification/requirements.lock` |
| 6 | `R6-13` reproducción | `run_all.sh /tmp/verify-run` con el venv del lock | RC 0; **38/38 salidas byte a byte idénticas** al baseline (`cmp` sobre `output_manifest.txt`: 0 diferencias) | este documento, §2 |
| 7 | `R6-32` SBOM | ver `sbom/README.md` | 6 ficheros CycloneDX (Python 1.6, Rust 1.3 ×4, Solidity 1.5) | `sbom/` |
| 8 | `R6-35` cobertura | `forge coverage --report summary` | `contracts/`: 98.93% líneas, 97.57% sentencias, 89.39% ramas, 100% funciones | `docs/audit/coverage-report.md` |
| 9 | `R6-36` Docker | `docker build -t diamond-framework-gate:local .` · `docker run --rm …` | imagen construida; gate dentro del contenedor **PASS=10 FAIL=0 SKIP=1** (G9 `pdflatex` no instalado) | `Dockerfile`, `.dockerignore` |
| 10 | `R6-36` Nix | — | **no ejecutado**: `nix` no está instalado; `flake.nix` se escribe pero no se valida | `flake.nix` |
| 11 | `R6-38` monitorización | — | documento de especificación, **sin infraestructura** | `docs/audit/monitoring-post-deploy.md` |
| 12 | `R6-39` copia del informe | copia con cabecera de revisión automatizada | guardada en la rama local, **no empujada** | `la fila R6-39 de open-items.md (el informe vive fuera del repo)` |

## 2. La reproducción del lock, medida

```bash
pip install --require-hashes -r verification/requirements.lock   # RC=0
python3 -c 'import numpy, scipy; print(numpy.__version__, scipy.__version__)'
# 2.2.6 1.15.3
PATH=/tmp/lock-test/bin:$PATH bash verification/run_all.sh /tmp/verify-run   # RC=0
```

Comparación con `verification/baseline_verified/`:

```bash
for f in $(sed 's#verification/baseline_verified/##' verification/output_manifest.txt); do
  cmp -s "/tmp/verify-run/$f" "verification/baseline_verified/$f" || echo "DIFIERE: $f"
done | wc -l
# 0
```

Cero. Las 38 salidas son idénticas byte a byte, y `manifest.txt` sólo difiere en
la columna `runtime_s` (36.81 s donde el baseline midió 34.48 s), que es tiempo
de pared y no entra en ningún hash. Los dos ficheros que el baseline tiene de más
(`fuji_block_time_output.txt`, `fuji_gas_output.txt`) son de red y `run_all.sh`
no los ejecuta.

**Nada se re-ancló:** el lock es un fichero nuevo, no está en
`output_manifest.txt` ni en `audit_manifest.sha256` (0 apariciones), no es un
`.py` (G1 sigue en 39) y no añade comandos al bloque «## Running» del README (G2
sigue en 38/38). El gate no lo ve, que es exactamente lo que se quería.

## 3. Gate después de cada paso

`PASS=11 FAIL=0 SKIP=0` al terminar los workflows, al añadir el lock, los SBOM,
la cobertura, el Dockerfile y `flake.nix`, y después del commit `e50ea0b`. G10
verifica el manifiesto contra el HEAD anclado y G11 re-deriva el ancla byte a
byte; ninguno de los dos se movió.

Dentro del contenedor el resultado es `PASS=10 FAIL=0 SKIP=1`: el único SKIP es
G9 (`pdflatex` no instalado en la imagen). Un SKIP no es un fallo, pero se dice:
si algún día G9 tiene que correr en la imagen, hay que añadir TeX y la imagen
pesa ~1 GB más.

## 4. Lo que no se ejecutó, y por qué

| Qué | Motivo |
|---|---|
| `R6-34` badges del README | editan `README.md` y piden el commit del DOI en `main`; se ejecuta **después**, no antes |
| `R6-33` fuzzing económico | conflicto `G4` / `T1-M4`, confirmado: no se ejecuta |
| Aderyn en local | glibc 2.35 < 2.39 (§1, paso 4) |
| Nix (`nix build`/`nix develop`) | `nix` no está instalado |
| Cobertura Rust (`tarpaulin`/`llvm-cov`) | ninguno instalado; añadirlo pide un pin nuevo que este paso no presupuestó |
| Push de la rama | pedido explícito: no se empuja |
