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
| Commits | `09ff377` (registro `R6-`, ya existía) + `3a64a7e` (este trabajo) |
| Remoto | **nada empujado**: `git ls-remote --heads origin` no lista esta rama y no tiene upstream |

**Consecuencia, y es la parte que importa:** esta rama se fusiona **después** del
tag de `v0.2.3`, nunca antes. Todo lo que hay aquí es aditivo y no toca el ancla,
pero `main` no tiene todavía `R-17`/`R-18`; fusionar antes del tag metería dos
sellos a la vez y el `merge-base` dejaría de ser una respuesta.

**Reescritura del 2026-11-03, antes de empujar.** El owner decidió que el informe
de terceros no se versiona: la rama se reescribió con `git filter-branch` sobre el
rango `d07a658..HEAD` —el límite es el commit que sella el ancla, y por eso `G10`
sigue verificando— para que el fichero no quede en ningún commit, y los objetos
quedaron purgados (`reflog expire` + `gc --prune=now`). Consecuencias que hay que
tener a la vista al leer esta tabla:

| Antes | Ahora | Por qué cambió |
|---|---|---|
| `970af51`, `1c2371e`, `1361dee`, `8020fde`, `09ff377` | iguales | su árbol no tocaba el fichero: el filtro es idempotente y el hash se conserva |
| `e50ea0b` | `3a64a7e` | introducía el fichero y las referencias a él |
| `319e574` | `47302e2` | lo documentaba; también cambian las citas que lo toman como «antes» (`audit-readiness.md`, `p08-degenerate-keys.md`) |
| `549d234` | `4a8ceec` | el arreglo de `P-08`, encima de una base reescrita |
| `9a75f82` | el HEAD de esta rama | commit de cierre (medida del bytecode + salida del informe): su hash no se cita porque cambia con cada enmienda |

Los cuatro `refs/cline/checkpoints` de esta sesión que apuntaban a los commits
viejos se borraron; el resto de checkpoints sigue. `git log --all --` del fichero
sale vacío, `git grep` en todos los commits alcanzables también, y el contenido se
conserva fuera del repo (kit externo, no incluido en el repo, sha256
`0b54e34c…63776`).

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
| 12 | `R6-39` copia del informe | copia con cabecera de revisión automatizada | guardada **fuera del repo** (kit externo, no incluido en el repo), no se empuja | fila `R6-39` de `open-items.md` |
| 13 | `R6-37` triaje de §2.2 | `forge test --match-path test/SlitherTriage.t.sol -vv` · `forge fmt --check` · `forge lint` · `forge test` (suite completa) | **11/11** en el fichero nuevo; suite completa **327 passed / 0 failed / 1 skipped** (14 suites); fmt limpio; lint sin avisos nuevos | §5 de este documento; §5 de `static-analysis-findings.md` |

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

### 2.1 Segunda pasada del lock: las tres pruebas, y una trampa

La primera pasada instaló el lock y reprodujo las 38 salidas. La segunda
(2026-11-02, misma sesión) añade lo que faltaba para que la afirmación no dependa
de que el wheel estuviera en la caché de pip:

1. **Instalación limpia, con caché**: `pip install --require-hashes -r
   verification/requirements.lock` en `/tmp/r6-37/venv-lock` → `numpy 2.2.6`,
   `scipy 1.15.3`, RC 0.
2. **Instalación limpia, sin caché**: la misma orden con `--no-cache-dir` en
   `/tmp/r6-37/venv-lock2`. Los 16.8 MB de numpy y los 37.7 MB de scipy se bajan
   de PyPI y se comprueban contra los hashes del fichero → RC 0, `OK 2.2.6
   1.15.3`. Sin esto, «instala con hashes» podía significar «acepta lo que ya
   tenía»; con esto significa que el byte servido por el índice es el que el
   fichero declara.
3. **Control negativo**: una copia del lock con los 38 digests puestos a cero
   (`sed` sobre `--hash=sha256:`). `pip install --require-hashes` **se niega**:
   `THESE PACKAGES DO NOT MATCH THE HASHES FROM THE REQUIREMENTS FILE`, y en la
   línea `Got` imprime `fc7b73d02efb0e18c000e9ad8b83480dfcd5dfd11065997ed4c6747470ae8915`,
   que es exactamente el digest que el lock declara para el wheel de numpy de
   linux x86_64. Un lock que no se puede hacer fallar no está midiendo nada.

La reproducción, con ese venv en el `PATH`:

```bash
PATH=/tmp/r6-37/venv-lock/bin:$PATH bash verification/run_all.sh /var/tmp/r6-37/verify-lock
# 38 scripts, EXIT 0 los 38 (awk 'NR>1 && $2!=0' -> sin filas)
for f in /var/tmp/r6-37/verify-lock/*_output.txt; do
  cmp -s "$f" "verification/baseline_verified/$(basename "$f")" || echo "DRIFT $f"
done   # -> 0 líneas: cero diferencias de contenido
```

Dos cosas que salieron de esta pasada y se dicen en vez de esconderse:

- **`run_all.sh` escribe `verification/output_manifest.txt` en el repo aunque el
  `OUT_DIR` esté fuera**, y lo escribe con rutas absolutas del `OUT_DIR`. Es el
  mismo fichero que cuenta `G2` y que hashea la Fase 0; después de una corrida a
  `/var/tmp` hay que restaurarlo (`git checkout -- verification/output_manifest.txt`)
  o el ancla deja de describir el árbol. Restaurado, `audit-gate.sh` vuelve a
  `PASS=11 FAIL=0 SKIP=0`. Es un footgun del orquestador, no del lock: va anotado
  aquí y no se toca `run_all.sh` en este pase.
- **`--resume` duplica filas**: reanudar tras una interrupción deja
  `heavy_tail_n5000.py` dos veces en `manifest.txt` (una por corrida; la segunda
  porque su fila se borra antes de re-ejecutar y la primera corrida no llegó a
  escribirla). El `manifest.txt` es un registro de ejecución, no una lista
  cerrada: lo que la Fase 0 hashea es `output_manifest.txt`, que se emite desde
  la lista de ficheros no vacíos y por eso sale con 38 líneas exactas. Las 38
  salidas de la corrida buena son las que `cmp` confirma idénticas.

## 3. Gate después de cada paso

`PASS=11 FAIL=0 SKIP=0` al terminar los workflows, al añadir el lock, los SBOM,
la cobertura, el Dockerfile y `flake.nix`, y después del commit `3a64a7e`. G10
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

## 5. El triaje de `§2.2` (paso 13), medido

Dos ficheros nuevos para el triaje, y uno más para la regresión de `P-08`; ninguno
sellado:

| Fichero | Qué es |
|---|---|
| `integrations/avalanche/test/SlitherTriage.t.sol` | 702 líneas, 11 tests (14 suites cuando se midió; hoy 15, con la de `P-08`) |
| `integrations/avalanche/test/mocks/AttackToken.sol` | 187 líneas; el adversario, no el acusado |
| `integrations/avalanche/test/P08DegenerateKey.t.sol` | 380 líneas, 13 tests (ninguno gateado desde el 2026-11-02; cinco añadidos el 2026-11-03), 15 suites en total; el apartado de `P-08` más abajo |

```bash
cd integrations/avalanche
forge test --match-path test/SlitherTriage.t.sol -vv
# Ran 11 tests for test/SlitherTriage.t.sol:SlitherTriageTest
# Suite result: ok. 11 passed; 0 failed; 0 skipped
forge test --match-path test/P08DegenerateKey.t.sol
# Suite result: ok. 8 passed; 0 failed; 0 skipped   (desde el 2026-11-02; antes 6+1 skipped)
forge test --force
# Ran 15 test suites: 335 tests passed, 0 failed, 1 skipped (336 total)
forge fmt --check    # sin salida, RC 0
forge lint           # sin avisos sobre los tres ficheros nuevos
```

> **Delta del 2026-11-03** (mismo árbol, otro día): `P08DegenerateKey.t.sol` pasa a
> **13 tests** —cinco más, uno por posición de `ic` y por forma de mutación— y la
> suite a **`340/0/1`**. No cambia el contrato ni el gas; lo que cambia es que los
> tests nuevos distinguen el arreglo de sus dos debilitamientos (§4.2 de
> `p08-degenerate-keys.md`). Las cifras de arriba son la medida del 2026-11-02 y se
> dejan como se midieron.

Cada test lleva en el nombre el identificador y la afirmación, así que el listado
de `-vv` se lee como una tabla de veredictos: `transferOut_…` (dos),
`pullTo_…` (tres), `send_…` (dos), `verify_…`, `wellFormed_…` (dos) y
`accepted_…`. El detalle de qué mide cada uno, y por qué los ocho hallazgos de
§2.2 quedan en ruido de la herramienta salvo el residual de conservación, está en
§5 de `docs/audit/static-analysis-findings.md` — aquí solo la medida.

Tres cosas que se aprendieron ejecutando, y que costaron una iteración cada una:

1. **El delta del `_pullTo` no admite un `transferFrom` reentrante sin
   allowance.** El token tiene que aprobar al vault desde dentro antes de
   depositar; sin eso el frame revierte por allowance y el test mide la cosa
   equivocada (`InexactTransfer` nunca llega a ejecutarse).
2. **`admit` no acepta cualquier escrow.** Hay que depositar lo que cubre el
   `declaredWad` **al tipo de cambio del token** (6 decimales: `1e12` por unidad)
   y declarar `Θ_r`, no un valor por debajo de escala: el `SF` del manager es
   función del par declarado, y con un `declaredWad` pequeño el `SF` cae por
   debajo del mínimo y la admisión revierte por umbral, no por lo que se quería
   medir.
3. **El `slash` pide el escrow completo en el vault antes de depositar.** Si se
   deposita menos que el importe del slash, el camino que se quiere medir
   (`_transferOut` con reentrada) no se ejecuta.

Ninguna de las tres es un hallazgo: las tres son el contrato funcionando. Se
apuntan porque un test que mide la cosa equivocada pasa igual y no se nota.

Un detalle de herramienta, porque cuesta media hora de depuración creérselo:
después de añadir un fichero de test, `forge test` puede contestar
**`No tests found in project!`** con `compilation skipped` —la caché se queda con
el inventario viejo— y **no** es que el fichero esté mal. `forge test --force`
(o `forge build --force`) recompila y la suite aparece entera: 15 suites,
333/0/2 (el `2` es `SafeFork` sin `FUJI_RPC_URL` y el rojo de `P-08`). En CI no
pasa porque el checkout no trae `cache/`.

### P-08: la clase entera, y por qué «rechazar la identidad» no basta

El PoC de §5.4 instalaba una clave hecha **sólo** de identidades, que es el caso
más pequeño. Empujarlo hasta el final da una clase, y la clase manda sobre el
arreglo: `pushPair` **descarta** el par identidad en vez de rechazarlo, así que
`_wellFormed` no mira el único valor que hace degenerada a una clave. Eso deja
**dos** formas de degeneración, no una:

1. `γ = O` y (`α = O` o `β = O`): la rama `n == 0` de `verify`.
2. `ic[i] = O` para todo `i >= 1` —ningún word atado— y una relación de
   emparejamiento que el instalador puede fabricar (`γ = β`, `ic[0] = -α`). En
   esta familia **ningún punto de la clave es el infinito**, así que ninguna
   comprobación basada en rechazar la identidad la detecta.

`docs/audit/p08-degenerate-keys.md` deriva las dos, ejecuta cinco familias
(`test/P08DegenerateKey.t.sol`), y propone un `_nonDegenerate` de 14 líneas que
las cierra todas. **Se aplicó el 2026-11-02** (decisión 7 de
`team1-reserved-work.md` §6): el test de regresión ya no está gateado, las cinco
familias afirman el rechazo, la suite mide 335/0/1 y el gas de
`verify`/`verifyThreshold` no cambia. Desde el 2026-11-03 mide `340/0/1`, con los
cinco tests de posición que fallan bajo cada mutación del arreglo. Lo que queda no
es la corrección: es el
**re-anclaje**, que no entra antes del merge de `v0.2.3` (`p08-degenerate-keys.md`
§4.1).

Lo que **no** se hizo en esa ronda, y quedó escrito: corregir `P-08` (rechazar la
identidad en `pushPair` o quitar el atajo `n == 0`) o escribir la asunción del
token hostil en `AVIPStakeVault`. Las dos tocan contratos y las dos son decisión
del owner. La primera se decidió el **2026-11-02** (decisión 7 de
`team1-reserved-work.md` §6) y está aplicada en el árbol, pendiente sólo del
re-anclaje; la segunda sigue esperando ese mismo re-anclaje.

La lista de criterios con la que se mide todo lo anterior está en
`docs/audit/audit-readiness.md` (siete criterios, cada uno con su comando y su
valor de hoy).


