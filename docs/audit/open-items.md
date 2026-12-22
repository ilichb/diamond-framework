# Open Items — registro único (N0)

## Qué es este fichero

Un índice de trabajo, no un documento de hallazgos. Cada fila apunta al texto
normativo que ya existe en otro sitio y añade lo único que faltaba: **con qué ID
se nombra y a qué carril está asignada**. La descripción, la severidad y el
estado viven en la fuente; si esta tabla y la fuente discrepan, manda la fuente.

Existe porque el plan de dos carriles —uno reservado y bloqueado, otro libre—
necesita que un ID signifique una sola cosa en los dos. No la significaba: hay
cuatro series `D`, dos `A-8`, dos `A-10` y dos `B-1…B-3` (§3). Con esos IDs,
«cerrar A-8» no identifica trabajo.

**No está en el ancla**, igual que `triage-external-review-2026-10-25.md` y
`anchor-receipts.md`: es estado de trabajo y se reescribe cuando cambia una
asignación. Un fichero de estado sellado obligaría a re-sellar el depósito por
cada fila nueva.

Estado verificado contra `9115ef5` (2026-10-27); §3.7 se actualizó el 2026-10-28
al cerrar `R5-1`/`R5-2`, §5 al abrir el registro de erratas del paper y §3.8 el
2026-11-02 al verificar el informe externo de esa fecha, sin re-verificar el
resto. Los conteos de §2 son medidas, no cifras tecleadas: el comando que los
re-deriva va en la última columna.

> **Status note (2026-12-22).** This index was last fully verified against
> `9115ef5` (2026-10-27) and has later notes through 2026-12-17; it is not the
> current roadmap. Current release, workstreams and exit criteria are in
> [`../roadmap.md`](../roadmap.md); current maturity is in
> [`../trl/README.md`](../trl/README.md). v0.3.1 (2026-12-21) corrected the
> paper/repository audit findings and was deposited as
> `10.5281/zenodo.25464249`; **P-12 and P-21 remain open** and are tracked in
> the roadmap (`W1`). Other rows should be re-triaged before being treated as
> current work.

## 1. Regla de nombrado

Un ID sin cualificar sólo es válido **dentro de su fichero**. Al cruzar
ficheros, se cualifica:

| Prefijo | Fuente |
|---|---|
| `P-` | `docs/audit/audit-2026-10-20-in-progress.md` |
| `R3-` | `docs/audit/triage-external-review-2026-10.md` (ronda 3) |
| `R4-` | `docs/audit/triage-external-review-2026-10-25.md` (ronda 4) |
| `PC-` | `docs/audit/post-closure-audit.md` |
| `IMP-` | `docs/architecture/implementation-plan.md` (decisiones de diseño) |
| `MPA-` | `docs/audit/triage-mapa-2026-10-22.md` (serie `M-`) |
| `R5-` | ronda 5: hallazgos de la revisión del 2026-10-27, definidos en §3.7 y desarrollados en `docs/architecture/p12-freshness-binding.md` |
| `R6-` | ronda 6: auditoría externa fechada 2026-11-02, verificada contra el repo en §3.8; el informe no se versiona (decisión del 2026-11-03: vive fuera del repo) |
| `R7-` | ronda 7: revisión de la metodología de este informe, 2026-11-26; la tabla y los puntos de re-anclaje viven en §6 |

Así `R3-A-8` (baseline de succinctness) deja de confundirse con `PC-A-8` (tabla
de runtimes del README), y `IMP-D-3` (layout de Foundry) con el `D-7` del paper.

## 2. Series y conteos

| Serie | Fuente | Rango | Filas | Numeración | Re-derivar |
|---|---|---|---|---|---|
| `P-` | `audit-2026-10-20-in-progress.md:45` | `P-01`…`P-40` | 40 | **congelada** | `grep -oE '^\| P-[0-9]+' docs/audit/audit-2026-10-20-in-progress.md \| sort -u \| wc -l` |
| `P-` disposición | `audit-2026-10-20-in-progress.md:3246` | `P-27`…`P-37` | 11 | misma numeración | `sed -n '3246,$p' docs/audit/audit-2026-10-20-in-progress.md \| grep -cE '^\| P-[0-9]+'` |
| `B-` | `triage-external-review-2026-10.md:677` | `B-1`…`B-7` | 7 | congelada; se amplía en §3.5 | `grep -cE '^\| B-[0-9]+ \|' docs/audit/triage-external-review-2026-10.md` |
| `A-` | `triage-external-review-2026-10.md:153-158, 530-660` | `A-1`…`A-22`, 4 con sufijo | 25 | congelada; mapa en `:805-821` | `grep -oE 'A-[0-9]+(-bis\|[ab])?' docs/audit/triage-external-review-2026-10.md \| sort -uV \| wc -l` |
| `C-` | `content-audit-pending.md` | `### C-` | 50 | congelada (`C-log`) | `grep -c '^### C-'` |
| `IMP-D-` | `implementation-plan.md:2874-2880` | `D-1`…`D-7` | 7 | congelada | `grep -cE '^\| D-[1-7] '` |
| `R3-D-` | `triage-external-review-2026-10.md:728-754` (viñetas, no tabla) | `D-1`…`D-4` | 4 | congelada | `grep -cE '^- \*\*D-[0-9]' docs/audit/triage-external-review-2026-10.md` |
| `R4-D` | `triage-external-review-2026-10-25.md:141-151` | `D1`…`D11` | 11 | congelada | `grep -cE '^\| D[0-9]+ \|'` |
| «D-7 del paper» | `docs/paper/main.tex` §6 | — | 1 | se cita con nombre, no con número | — |
| `MPA-M-` | `triage-mapa-2026-10-22.md:61` | `M-01`… | 18 | **local**: no cruza de carril | `grep -cE '^\| M-[0-9]+'` |
| `V-` | — | — | 0 | **no existe** (§3.5) | `grep -rn 'V-8' docs/ --exclude=open-items.md` → 0 |
| `R5-` | aquí §3.7 (no tienen otro hogar todavía) | `R5-1`, `R5-2` | 2 | nueva; **cerrada** 2026-10-28 | `grep -cE '^\| .R5-[0-9]. ' docs/audit/open-items.md` |
| `R7-` | aquí §6 | `R7-01`…`R7-21` | 21 | nueva; revisión de método 2026-11-26 | `grep -cE '^\| R7-[0-9]+ ' docs/audit/open-items.md` |
| `R6-` | aquí §3.8 (no tienen otro hogar todavía) | `R6-01`…`R6-39` | 39 | nueva; **sin triar** | `grep -cE '^\| `R6-[0-9][0-9]` \|.*\| (confirmado|refutado|desfasado|—) \| [ABC] \|' docs/audit/open-items.md` |

`P-` tiene 51 filas y 40 IDs: las 11 de más son la tabla de disposición de
`:3246`, indexada por los mismos IDs. No es una colisión. Igual con `A-`: son 25
tokens y no 26 porque `A-16` sólo existe como `A-16a` y `A-16b`.

## 3. Colisiones y resolución

### 3.1 Cuatro series `D`

`D-3` no es «recursión»: es el layout de Foundry, ya decidido (*Keep current*,
`IMP-D-3`). La recursión es `R3-A-10`. Y `R4-D10` es ACP-77, no una decisión de
diseño. Resolución: `IMP-`, `R3-`, `R4-` obligatorios al cruzar; `D-` a secas
sólo dentro del fichero que lo define.

### 3.2 `A-8` (dos ítems distintos)

| ID cualificado | Qué es | Dónde |
|---|---|---|
| `R3-A-8` | baseline de succinctness; el vuelco de §4.5 si baja de ~206k | `triage-external-review-2026-10.md:597` |
| `PC-A-8` | tabla de runtimes del README sin procedencia y con deriva | `post-closure-audit.md:153` |

### 3.3 `A-10` (dos ítems distintos)

| ID cualificado | Qué es | Dónde |
|---|---|---|
| `R3-A-10` | recursión: Bulletproofs sobre BN254 no nativo | `triage-external-review-2026-10.md:538` |
| `PC-A-10` | el log de evidencia apuntaba a un directorio no versionado | `post-closure-audit.md:189` |

Dentro de la ronda 3, `A-11` y «A-10 (wording)» se funden en `A-10` por decisión
del propio documento (`:811-812`, «confirmed (same item)»). Eso no es colisión:
es el mapa de renumeración que este fichero toma como precedente (§5).

### 3.4 `B-1…B-3` (dos usos)

| ID cualificado | Qué es | Dónde |
|---|---|---|
| `B-1` | `bindManager` pasa al constructor | `triage-external-review-2026-10.md:677` |
| `B-2` | escribir `DeployFujiPhase1.s.sol` | idem `:678` |
| `B-3` | escribir `DeployBurnSink.s.sol` | idem `:679` |
| `PC-B-1…B-3` | sondas de mutación del gate (registro reducido, log movido, par borrado) | `post-closure-audit.md:206-208` |

### 3.5 IDs nuevos, y `V-8`

`V-8` no existe en el repo (`grep -rn 'V-8' docs/ --exclude=open-items.md` → 0;
sin el `--exclude`, este mismo fichero lo cuenta). Es un ID externo, y el
plan lo usaba para dos cosas distintas: extender el gate y anotar `SafeFork`.
Resolución: los dos son acciones de trabajo, así que entran en la serie `B-` por
el final, y este fichero los define:

| ID nuevo | Qué es | Carril |
|---|---|---|
| `B-8` | extender el gate (lo que el plan llamaba `V-8`) | `R4`, re-seal-gated |
| `B-9` | `SafeForkTest` se salta por diseño sin `FUJI_RPC_URL`: omisión explícita en docs; **ejecutado con RPC 2026-12-17 → test 1 passed / 0 skipped; suite 355/0/0 con RPC, 354/0/1 offline**, evidencia `docs/audit/evidence/2026-12-17-safefork-gap3.md` | `L5` |
| `B-10` | getter de `MAX_NORM` (el límite está fijado por test, no legible on-chain) | `R4` |

`B-8`…`B-10` no están en la tabla de `:677`; se pliegan en la próxima revisión
del triaje, que es donde vive la serie `B-`.

### 3.6 `P-27`…`P-37` no se renumeran

La tabla de `:3246` ya define, para esos 11 IDs, **disposición, cambio mínimo y
criterio de cierre**. Los carriles no inventan criterios: importan esos. Si un
carril cierra un `P-27`…`P-37` sin cumplir la columna «Cierre verificable», no lo
ha cerrado.

### 3.7 `R5-`: dos divergencias de convención, medidas y cerradas

Ninguna de las dos rompía un despliegue, y por eso importaban: las dos fallaban
cerrado y ninguna suite las podía ver, porque cada lado se comparaba consigo mismo.
Las dos estaban **fuera de la solicitud** (descubiertas después del envío) y por eso
son carril libre, no reservado.

| ID | Qué era | Carril | Estado |
|---|---|---|---|
| `R5-1` | el fondo del árbol keccak no coincidía: `AVIPRegistry.verifyEntry:410` empieza en `keccak256(abi.encodePacked(leaf))` y `commitment.rs:98-112` plegaba `Entry::leaf()` sin ese hash. Medido con el fixture del propio repo (`keccak256_vectors.txt`): `verifyEntry` **rechazaba** la raíz y la prueba del data layer y **aceptaba** su propio árbol para las mismas cuatro entradas. `commitment.rs:114-116` afirmaba lo contrario | libre (`L5`), descubierto tras el envío | **cerrado 2026-10-28**: gana el contrato — el data layer adopta `bottom_node` = `keccak256(Entry::leaf())`, `root(4)` pasa a `0x6d7dbeea…` (el valor que el contrato ya calculaba) y el comentario dice lo que el código hace. Vector cruzado real en `integrations/avalanche/test/DatalayerInclusion.t.sol`, emitido desde Rust por `src/zk/scripts/merkle_fixture.sh` |
| `R5-2` | el fixture `AVIPRegistry.t.sol:1043-1050` duplicaba y hasheaba el nodo impar, mientras la regla especificada (`implementation-plan.md:2033,2065`) y `commitment.rs` lo promocionan sin hashear. Para `N = 500` el nivel 125 es impar: dos raíces distintas para las mismas 500 hojas | libre (`L5`), descubierto tras el envío | **cerrado 2026-10-28**: era un bug del helper de test, no del contrato. `_buildTree` promociona; el tensor del data layer (`TENSOR_ROOT`) es ahora la aserción que falla si vuelve la duplicación |

Por qué gana el contrato: ya está desplegado, y cambiarlo es bytecode y redespliegue;
cambiar Rust cuesta menos y no toca nada de lo que congela la ceremonia. La decisión
no era del memo de `L1`; la tomó el owner el 2026-10-28 y por eso `R5-1` deja de ser
precondición pendiente de la opción (b) de `P-12` — sigue siendo precondición, pero
ya está cumplida. La medición y el razonamiento están en
`docs/architecture/p12-freshness-binding.md` §7, y las dos están validadas por
mutación: revertir cualquiera de los dos arreglos hace fallar un test.

### 3.8 `R6-`: la auditoría del 2026-11-02, verificada contra este repo

Llegó un informe externo fechado 2026-11-02, 15 KB, que audita «v0.2.2» y trae
afirmaciones comprobables sobre tests, gate, dependencias, CI y decisiones de
diseño. No está versionado: vive fuera del repo (copia en `~/Descargas/`). Se
registra aquí porque **todavía no son ítems accionables**: una fila de §4 implica
carril decidido, y más de la mitad de estas filas no piden cambio en este repo
(el informe acierta y no hay nada que hacer, o se equivoca y lo que hay que
corregir es el informe). Cuando alguna se trie, se mueve a §4 con su carril.

`R6-` estaba libre: `git grep -c 'R6-'` → 0 en todo el árbol. No colisiona con
`P-`, `B-`, `MPA-M-`, `R3-`, `R4-`, `R5-`, `PC-` ni con las filas `T1-M`. Se
numera desde `R6-01` y no se reutiliza ningún número (§5).

Clases, según toquen o no el conjunto sellado (los 11 pares de
`verification/anchor_root.sha256`): **`A`** no lo toca (documento no sellado, o
fichero fuera de los manifiestos); **`B`** lo toca o puede mover uno de los 35
outputs ⇒ todos los `B` irían a un **re-anclaje único**, agrupados; **`C`** no
produce cambio en este repo (el defecto está en el informe, o el trabajo es una
decisión del owner). Veredictos: `confirmado`, `refutado`, `desfasado`; `—` en
las filas que no son afirmaciones del informe.

La clase es una propiedad de **cómo se implementa**, no del hallazgo, y por eso se
puede bajar: las cuatro filas que empezaron como `B` (`R6-13`, `R6-30`, `R6-31`,
`R6-37`) pasaron a `A` el 2026-11-02 al encontrarles una implementación que no
toca ningún fichero sellado — ficheros nuevos (`ci-foundry.yml`, `ci-rust.yml`,
`ci-static.yml`, `verification/requirements.lock`) en vez de editar los que están
en el ancla. **Hoy no queda ninguna fila `B`**, y por tanto no hay re-anclaje
pendiente por este informe.

| ID | Qué afirma el informe | Cómo se verificó | Veredicto | Clase | Carril / conflicto |
|---|---|---|---|---|---|
| `R6-01` | «317 tests Foundry (316 pass + 1 skip)» | `forge test --offline` en `integrations/avalanche`: `316 tests passed, 0 failed, 1 skipped (317 total)` | confirmado | C | — |
| `R6-02` | «143 Rust tests» (§1) | `cargo test --offline` en los cuatro crates: 40 + 53 + 50 + 36 = **179**. El propio §4 del informe lista esos cuatro números: la cifra de 143 no se deriva de nada | refutado | C | — |
| `R6-03` | Rust por crate: 53 / 40 / 50 (+1 ignorado) / 36 (+1 ignorado) | ídem: 53, 40, 50 con 1 ignorado, 36 con 1 ignorado | confirmado | C | — |
| `R6-04` | «39 scripts Python (38 numerados + `eip_cost_check`)» | `find verification -maxdepth 2 -name '*.py' \| wc -l` → 39, pero la corrida sellada es **38**: `count_manifest.txt` dice `scripts 38`, `verification/README.md` tiene 38 comandos y `G2` compara contra ese 38; `eip_cost_check.py` se ejecuta aparte en `G7` | confirmado | C | — (el 39 cuenta ficheros, no la corrida) |
| `R6-05` | «`audit-gate.sh` → PASS=11 FAIL=0 SKIP=0» | `bash verification/audit-gate.sh` en `8020fde`: `PASS=11 FAIL=0 SKIP=0`, exit 0 | confirmado | C | — |
| `R6-06` | CI: «ejecuta `audit-gate.sh` + `eip_cost_check.py`; sin forge, cargo, clippy, slither ni pdflatex» | `.github/workflows/audit-gate.yml` (27 líneas): checkout con `fetch-depth: 0`, Python 3.10, `pip install -r verification/requirements.txt`, dos comandos en un paso; no hay segunda job | confirmado | C | — |
| `R6-07` | «Actions pinneadas a SHA (`11d5960a…`, `a26af69b…`)» | workflow:15 `actions/checkout@11d5960a…` y :19 `actions/setup-python@a26af69b…`, cada uno con su tag en comentario | confirmado | C | — |
| `R6-08` | «Ancla OTS verificada contra bloques Bitcoin 972956, 972959, 973014» | `ots info verification/anchor_root.sha256.ots` → **4 `PendingAttestation`, 0 `BitcoinBlockHeader`**. Esos tres bloques son del root **anterior**: `ots-history/anchor_root-ca836947.sha256.ots` tiene 3 atestaciones Bitcoin, y `v0.2.2-notes.md:87` los describe como el root precedente | desfasado | C | — |
| `R6-09` | Cabecera: «v0.2.2 (2026-10-25, commit `f9745a6`, Oct 28 2026)» | tag `v0.2.2` → `b32ddbf`, 2026-10-26 09:31. `f9745a6` es 23 commits **después** (2026-10-28 19:30) y no lleva tag: `git describe` = `v0.2.2-23-gf9745a6`. Lo auditado es HEAD de `main`, no el release | desfasado | C | — |
| `R6-10` | «`sha3 = 0.10.9` está desactualizado; revisar `0.10.8+`» (rec. #7) | `src/zk/Cargo.toml:63` `sha3 = "=0.10.9"`; `cargo tree -i sha3` → `sha3 v0.10.9` lo piden `avip_zk_prover` y **`bulletproofs v5.0.0`**, así que 0.11/0.12 no resuelven sin parchear `bulletproofs`; OSV → `{}`, es decir **ningún advisory conocido**, que no es lo mismo que «sin riesgo» (OSV sólo sabe lo que le han reportado); crates.io sí tiene `0.11.0` y `0.12.0`, pero la versión que recomienda el informe no existe como parche (`0.10.8` es anterior a `0.10.9`) | confirmado | A | **cerrado 2026-11-02**: desactualizado, sin riesgo conocido, **no se actúa**; tocarlo exige el carril reservado `src/zk` |
| `R6-11` | «sin SBOM» (dimensión Dependencias) | `git ls-files \| grep -icE 'sbom\|cyclonedx\|bom\.json'` → 0 | confirmado | A | — |
| `R6-12` | premisa de #10: «la serie 0.10.x tiene parches de seguridad posteriores» | OSV (`api.osv.dev/v1/query`, crates.io, `sha3 0.10.9`) → `{}`: ningún advisory conocido. No hay CVE ni RUSTSEC que citar | refutado | C | — (desactualizado ≠ vulnerable) |
| `R6-13` | «`numpy>=1.24`, `scipy>=1.10` sin pin» | `verification/requirements.txt`: dos líneas sin hashes | confirmado | A | `verification/requirements.lock` **nuevo** (hashes, generado con las versiones que reproducen las 38 salidas, no las del informe); ni `G2`, ni `count_manifest.txt` ni ningún manifiesto lo cuentan |
| `R6-14` | «No se documenta mecanismo de pausa o emergency shutdown» | no hay `pause`/`Pausable` en `integrations/avalanche/contracts` (grep vacío), pero **sí está documentado como decisión de alcance**: `triage-mapa-2026-10-22.md:74` (`M-14`, «decisión de alcance (§11 y M8), no un olvido»), `checklist-matriz-evidencia-2026-10-22.md:85` (`E-10`) y `implementation-plan.md:2394` («no owner, pause, upgrade path or setter») | refutado | C | **conflicto `T1-M1`**: «guardian rotation, pause» (`team1-reserved-work.md:89`) |
| `R6-15` | «documentar un plan de migración/upgrade para el registry; hoy la historia se pierde si se redeploya» (rec. #10) | está decidido y escrito: `fase4-decisions.md:37` (DEC-2 — el verifier sigue mutable **para no** perder `_roots`/`_changedEntries` en un redeploy) y `implementation-plan.md:2394` (el vault no tiene owner, pause ni upgrade path) | desfasado | C | **conflicto `T1-M3`** (Redeploy) |
| `R6-16` | «guardian inmutable: no hay path de rotación» (SEC-02; rec. #3) | `AVIPRegistry.sol:126` `address public immutable guardian`; no hay setter ni propuesta de rotación para ese rol | confirmado | C | **conflicto `T1-M1`**: «guardian rotation» |
| `R6-17` | «`CHANGE_DELAY = 2 days`» (SEC-04) | `AVIPRegistry.sol:134` `uint256 public constant CHANGE_DELAY = 2 days` | confirmado | C | — |
| `R6-18` | «sequencer y guardian separados en runtime» (SEC-03 / `P-10`) | `AVIPRegistry.sol:183` y `:223` `revert RolesCollapsed()` | confirmado | C | — |
| `R6-19` | «nonce anti-replay por `(source, originSender, nonce)`» (SEC-05) | `AVIPMessageEndpoint.sol:147` (nonce monótono por destino) y `AVIPCommitmentRelay.sol:35` (`(source, epoch)` se rechaza aunque el nonce sea nuevo) | confirmado | C | — |
| `R6-20` | «`UnknownEpoch` revierte hasta que se postea un epoch» (SEC-06) | `AVIPRegistry.sol:428` `if (root == 0) revert UnknownEpoch(epoch)` | confirmado | C | — |
| `R6-21` | «R5-1/R5-2 remediados» (SEC-07) | §3.7 y las filas `R5-1`/`R5-2` de §4: cerrados el 2026-10-28 y validados por mutación | confirmado | C | — |
| `R6-22` | «`forge lint`: 4 notas, 0 warnings; `forge fmt --check` limpio» | `forge fmt --check` sin salida; `forge lint` → 4 `note[unsafe-cheatcode]`, 0 warning, 0 error | confirmado | C | — |
| `R6-23` | «`cargo clippy --all-targets -- -D warnings` limpio» | los cuatro crates: 0 warning y 0 error con `-D warnings` | confirmado | C | — |
| `R6-24` | «Zenodo DOI 10.5281/zenodo.23651484 resuelve» | `zenodo.org/api/records/23651484` → registro `23651484`, creado 2026-10-25T23:22Z, concepto `23268373` | confirmado | C | — |
| `R6-25` | «Fuji block 60067820 (chain 43113)» | RPC público `api.avax-test.network`: `eth_chainId` = 43113; `eth_getBlockByNumber(60067820)` devuelve bloque (ts `0x6adf9dfa` = 2026-10-26 18:37 UTC) | confirmado | C | — |
| `R6-26` | «solc 0.8.33, cancun, `optimizer = false`; invariantes 48×32» | `integrations/avalanche/foundry.toml`: `solc = "0.8.33"`, `evm_version = "cancun"`, `optimizer = false`, `[invariant] runs = 48`, `depth = 32` | confirmado | C | — |
| `R6-27` | «5+ fuzz tests en el manager» | `grep -c 'function testFuzz'`: 2 en `AVIPValidatorManager.t.sol`, 3 en `M7dTransport.t.sol`, 2 en `M8StakeVault.t.sol` → 7 | confirmado | C | — |
| `R6-28` | rec. #1: auditoría externa de seguridad | `team1-reserved-work.md:2` `RESEARCH_PROPOSAL_STATUS: closed`; la auditoría es `G1` y con la línea 2 cerrada las cinco filas `G` están dormidas | confirmado | C | **conflicto `G1`** (dormido) |
| `R6-29` | rec. #2: ceremonia de trusted-setup | es `G3`, línea 2 cerrada; además el orden está decidido: `P-08` → decisión de `P-12` → congelar → `G3` → `T1-M3` | confirmado | C | **conflicto `G3`** (dormido) |
| `R6-30` | rec. #4: «CI completo: Foundry + Cargo + pdflatex + Slither» | se resuelve **sin tocar** `audit-gate.yml` (par 7 del ancla): jobs nuevos en ficheros nuevos, `.github/workflows/ci-foundry.yml`, `ci-rust.yml` y `ci-static.yml`, con acciones fijadas por SHA completo y la toolchain de Foundry fijada por tag | — | A | `.github/workflows/ci-foundry.yml`, `ci-rust.yml` |
| `R6-31` | rec. #5: pinnear Python con hashes (pip-tools/pip-audit) | mismo trabajo que `R6-13`, en el mismo fichero nuevo | — | A | `verification/requirements.lock` |
| `R6-32` | rec. #6: SBOM de las tres capas | ver `R6-11` | — | A | — |
| `R6-33` | rec. #8: fuzzing económico con Echidna/Medusa | `G4` de la propuesta cerrada; `T1-M4` ya incluye «mutation campaign with tooling» | confirmado | C | **conflicto `G4` / `T1-M4`** |
| `R6-34` | rec. #11: badges de CI en el README | `README.md` no está en ningún manifiesto: `grep -cE 'README' verification/output_manifest.sha256` → 0, y lo mismo en `audit_manifest.sha256` | confirmado | A | — |
| `R6-35` | rec. #12: métricas de cobertura (`forge coverage`, `cargo-tarpaulin`) | `git ls-files \| grep -icE 'tarpaulin\|coverage'` → 0; no hay job de cobertura en CI | confirmado | A | — |
| `R6-36` | rec. #13: containerización (Docker/Nix) | `git ls-files \| grep -icE 'dockerfile\|flake\.nix\|docker-compose'` → 0 | confirmado | A | — |
| `R6-37` | rec. #14: Aderyn o Slither en CI | mismo fichero nuevo que `R6-30`: `.github/workflows/ci-static.yml`, en modo informativo (`continue-on-error`), sin tocar el workflow sellado | confirmado | A | `ci-static.yml` + §3.9 |
| `R6-38` | rec. #15: monitorización post-deploy | no existe documento de alertas; el despliegue es Fuji-only (`R6-25`) | confirmado | A | — |
| `R6-39` | (no es del informe) archivar el informe dentro del repo | **decidido en contra el 2026-11-03**: el informe no se versiona; la copia con cabecera vive fuera del repo (kit externo, no incluido en el repo, sha256 `0b54e34c…63776`) y el estado queda en §3.9 | — | A | **hecho sin copia en el repo** |

Lectura de la tabla: **29 confirmadas, 3 refutadas, 3 desfasadas** y 4 filas que
no son afirmaciones del informe (`R6-30`, `R6-31`, `R6-32`, `R6-39`). De las 39,
**27 son clase `C`** (no piden cambio en este repo: aciertan y no hay nada que
hacer, o son decisión del owner), **12 son `A`** (documento o fichero no sellado)
y **ninguna es `B`**. Ejecutadas en la rama `research/audit-r6-2026-11-02` el
2026-11-02, sin tocar ficheros sellados: `R6-13`/`R6-31` (lock con hashes),
`R6-30` (CI Foundry y Rust), `R6-37` (Slither/Aderyn informativos), `R6-32`
(SBOM), `R6-34` (badges, **no** ejecutado: espera al DOI en `main`), `R6-35`
(cobertura), `R6-36` (Docker/Nix), `R6-38` (monitorización) y `R6-39` (informe
sacado del repo). El estado de cada una, con su evidencia, va en §3.9.

**Los conflictos, que son la razón de que esto sea un registro y no una lista de
tareas.** Nueve filas pidieron trabajo que ya está asignado a otro carril, o que una regla
del repo prohíbe; dos de ellas dejaron de ser conflicto al implementarse en
ficheros nuevos (`R6-30`, `R6-37`) y una se cerró sin actuar (`R6-10`). Quedan
seis:

| Fila | Pide | Ya está en |
|---|---|---|
| `R6-14` (rec. #9) | pausa de emergencia | `T1-M1`, columna «Row»: «guardian rotation, pause» |
| `R6-16` (rec. #3) | rotación del guardian | `T1-M1`, misma celda |
| `R6-15` (rec. #10) | plan de migración del registry | `T1-M3` (Redeploy), y la razón está escrita en DEC-2 |
| `R6-28` (rec. #1) | auditoría externa | `G1`, dormido con `RESEARCH_PROPOSAL_STATUS: closed` |
| `R6-29` (rec. #2) | ceremonia | `G3`, dormido por la misma línea |
| `R6-33` (rec. #8) | fuzzing económico | `G4` (dormido) y `T1-M4` (mutation campaign) |

Ninguna de estas seis se ejecuta desde aquí. Las que no chocan con nada y el
informe acierta —SBOM, containerización, cobertura, monitorización— son clase `A`,
no mueven el ancla, y ya están ejecutadas en §3.9; siguen siendo trabajo de
mantenimiento, no hallazgos.

### 3.9 `R6-`: estado de ejecución (2026-11-02)

Ejecutado en `research/audit-r6-2026-11-02`, que **cuelga de `wip/v0.2.3`**
(`merge-base` = `8020fde`), no de `main` (`f9745a6`): se fusiona **después** del
tag de `v0.2.3`, nunca antes. Nada empujado. Evidencia completa, comando a
comando: `docs/audit/execution-r6-2026-11-02.md`.

| Fila | Qué se hizo | Evidencia | Estado |
|---|---|---|---|
| `R6-13`, `R6-31` | `verification/requirements.lock` con hashes (numpy 2.2.6, scipy 1.15.3), instalado con `--require-hashes` en venv limpio **con y sin caché de pip**; control negativo (38 digests a cero) **rechazado** por pip; las **38 salidas se reproducen byte a byte** (`cmp`: 0 diferencias) | `verification/requirements.lock` §«Comprobado el 2026-11-02»; `execution-r6-2026-11-02.md` §2.1; no está en ningún manifiesto, no mueve G1 (39) ni G2 (38/38) | **hecho** |
| `R6-30` | `ci-foundry.yml` (fmt, build, test, lint informativo) y `ci-rust.yml` (matriz de 4 crates, clippy `-D warnings`); acciones por SHA completo, Foundry v1.5.1 fijado | gate local equivalente: 316/0/1 en Foundry y 179/0 en Rust | **hecho** |
| `R6-37` | `ci-static.yml` con Slither 0.11.6; Aderyn 0.3.4 quedó retirado por Cyfrin el 2026-12-10 y su job se eliminó; **53 hallazgos históricos transcritos** | `docs/audit/static-analysis-findings.md` | **hecho**; Aderyn histórico, Slither activo |
| `R6-37` (triaje) | los ocho Medium/High de §2.2 clasificados con tests contra los contratos **reales**: `SlitherTriage.t.sol` (11 tests) y el adversario `AttackToken`; veredictos en §5 del mismo documento | `forge test --match-path test/SlitherTriage.t.sol` → **11/11**; suite completa **327 passed / 0 failed / 1 skipped** (14 suites); `forge fmt --check` limpio; `forge lint` sin avisos nuevos (sus 4 notas son de antes y están en `DeployScripts.t.sol`) | **hecho**; no se corrige nada (decisión del owner) |
| `R6-37` (P-08) | análisis de la **clase entera** de claves degeneradas, no del ejemplo: definición, dos familias necesarias y suficientes, **cinco familias ejecutadas** (una de ellas sin ningún punto en el infinito), arreglo mínimo y test de regresión | `docs/audit/p08-degenerate-keys.md`; `test/P08DegenerateKey.t.sol` → **13 passed** (8 del cierre + 5 de posición/mutación, §4.2); la corrección se **aplicó el 2026-11-02** (decisión 7 de `team1-reserved-work.md` §6) y el gate `P08_RED` desapareció: suite 340/0/1, gas de `verify`/`verifyThreshold` idéntico, gate 11/11 | **hecho**; falta sólo el re-anclaje, no antes del merge de `v0.2.3` |
| `R6-32` | SBOM CycloneDX de las tres capas: Python, Rust (4 crates), Solidity | `sbom/` + `sbom/README.md` | **hecho** |
| `R6-35` | `forge coverage`: `contracts/` 98.93% líneas / 100% funciones | `docs/audit/coverage-report.md` | **parcial**: Rust sin medir (falta el tool) |
| `R6-36` | `Dockerfile` + `.dockerignore` (imagen con digest, gate en PASS=10/FAIL=0/SKIP=1) y `flake.nix` | `Dockerfile`, `flake.nix` | **Docker hecho; Nix sin validar** (`nix` no instalado) |
| `R6-38` | especificación de monitorización post-despliegue, con las señales que ya existen en los contratos | `docs/audit/monitoring-post-deploy.md` | **hecho** como documento, **sin infraestructura** |
| `R6-39` | copia del informe con cabecera «revisión automatizada de terceros, no auditoría externa» | esta tabla (fila `R6-39`); el informe vive **fuera del repo**, en kit externo, no incluido en el repo (sha256 `0b54e34c…63776`) | **hecho; el repo no lo guarda** |
| `R6-34` | no ejecutado a propósito: los badges editan `README.md` y esperan al commit del DOI en `main` | — | **pendiente del owner** |
| `R6-33` | no ejecutado: conflicto `G4` / `T1-M4` confirmado | §3.8 | **no se ejecuta** |
| `R6-10` | cerrado sin actuar: `bulletproofs 5.0.0` depende de `sha3 0.10.x`; OSV sin resultados es ausencia de advisories **conocidos**, no de riesgo | §3.8 | **cerrado** |

Con esto la clase `B` queda en **0 filas**: las cuatro que estaban ahí
(`R6-13`, `R6-30`, `R6-31`, `R6-37`) tienen implementación en ficheros nuevos y
ninguna toca el ancla.

**Los conteos de Foundry cambian con el triaje de `R6-37`, y el cambio es el
esperado:** la fila 1 de §1 de
`execution-r6-2026-11-02.md` midió **316/0/1** (13 suites) y `R6-01` verificó
**317** en el informe; con `SlitherTriage.t.sol` la suite mide **327/0/1**
(14 suites), es decir +11 tests y +1 suite, ni un `[FAIL]` más. Con
`P08DegenerateKey.t.sol` mide **333/0/2** (15 suites): +6 tests que pasan y +1
que se salta a propósito (el rojo gateado). **Desde el 2026-11-02 la suite mide
335/0/1**: el rojo dejó de saltarse y se convirtió en la aserción
`test_P08_theConstructorRefusesEveryDegenerateKey`, así que el skip que queda es
sólo `SafeFork`. **Desde el 2026-11-03 mide 340/0/1**: cinco tests más en el mismo
fichero, uno por posición de `ic` y por forma de mutación (§4.2 de
`p08-degenerate-keys.md`), sin tocar el contrato. Las tres cifras antiguas siguen
siendo ciertas: son medidas de antes, no estimaciones corregidas.
Lo que **no** se mueve es nada sellado: `G1` sigue en 39 (no hay `.py` nuevo),
`G2` en 38/38 (no hay comando nuevo en el bloque «## Running» del README) y los
ficheros nuevos no están en `output_manifest.txt` ni en `audit_manifest.sha256`.



## 4. Los 52 ítems accionables y su carril

Esta sección no incluye las filas `R6-`: viven en §3.8 (triaje) y §3.9
(ejecución), así que los dos conteos de abajo (52 y 30) siguen siendo válidos y el
comando que los re-deriva sigue midiendo lo mismo.

Carriles: `G` financiado por la propuesta de $50k (`G1`…`G5` en
`team1-reserved-work.md`, gobernado por `RESEARCH_PROPOSAL_STATUS`), `T1-M1`…`T1-M4`
reservado y bloqueado por el mini grant de Team1 (`GRANT_STATUS`), `L0`…`L7` carril
libre, `—` sin carril. Las etiquetas `R1`…`R4` están retiradas: la solicitud enviada
las sustituyó por los cuatro hitos, y el mapa es `R1`→`T1-M1`, `R2`→`T1-M2`,
`R3`→`T1-M3`, `R4`→`T1-M4`.

`—` es una respuesta, no un olvido: 30 de los 52 no están asignados, y asignarlos
«porque sí» es lo que produjo la lista de 15 que no coincidía con lo financiado.
Se re-deriva con
`sed -n '/^## 4\./,/^## 5\./p' docs/audit/open-items.md | grep -cE '^\| (P-|B-|R5-)'`
para el total (52) y el mismo rango con `grep -E '^\| (P-|B-|R5-)' | grep -cE '\| — \|$'`
para los no asignados (30; `R5-1` contaba como `—` y pasó a `L5` al cerrarse el
2026-10-28).

| ID | Resumen (paráfrasis; el texto manda) | Carril |
|---|---|---|
| P-01 | la prueba de admisión es global, no está atada al validador | — |
| P-02 | `f_c` no ata el score a un validador ni a la procedencia de eventos | — |
| P-03 | tres semánticas incompatibles de `T` (paper, data layer, bridge) | — |
| P-04 | `certifiedNorm` del prover limitado a `< 2^64` (18.4467 WAD) | — |
| P-05 | `bindManager` del vault es una carrera de despliegue | `T1-M1` |
| P-06 | el fee por época no se enforcea on-chain | — |
| P-07 | paper/plan/README afirman un binding que el código no tiene | — |
| P-08 | `Groth16Verifier` acepta una clave degenerada | ~~`T1-M1`~~ → libre por decisión 7 (2026-11-02); aplicado, pendiente el re-anclaje |
| P-09 | con token de 0 decimales, `debit` redondea el slash a 0 | `T1-M1` |
| P-10 | el guardian puede proponerse a sí mismo como sequencer | — |
| P-11 | `requiredStake` queda obsoleto tras una eyección | — |
| P-12 | la freshness `γN` sólo se comprueba sobre el delta declarado | `L1`+`T1-M2` |
| P-13 | el verifier acepta `certifiedNorm + r` (input no canónico) | — |
| P-14 | `AVIPSlashingChannel` descarta `epoch`, `ingestionDigest` y los WAD | — |
| P-15 | `AVIPBurnSink.receiveFunds` es permissionless | — |
| P-16 | un solo `_roots[epoch]` no puede ser a la vez raíz de V3 y de la capa | — |
| P-17 | la admisión se evalúa una vez: sin recertificación ni reprecio | `T1-M2` |
| P-18 | el bounty `B` no tiene ruta de pago | `T1-M2` |
| P-19 | el agregador Frobenius permite pasar `Θ_r` con una sola celda | — |
| P-20 | §2.4: los momentos tabulados son el límite `λ = 0` | `T1-M4` |
| P-21 | §7.5: `γ` acota entradas cambiadas, no la duración del fraude | `L1` |
| P-22 | §2.5: `π(r)` se despeja de la `C_R` elegida (consistencia circular) | — |
| P-23 | §8: el bootstrap usa otro `C_R` que el mapeo de §2 | — |
| P-24 | `F0* = 0.05` se calcula en `T = 0`, fuera del dominio admisible | — |
| P-25 | erratas y sobreafirmaciones menores | — |
| P-26 | los guards de despliegue no son fail-closed fuera del runbook | `T1-M1` |
| P-27 | el detector de colusión no está conectado al estado de reputación | — |
| P-28 | el «piso financiero» `0.2Θ` se presenta como garantía de seguridad | — |
| P-29 | el README promete una confianza mínima que v1 no tiene | — |
| P-30 | `π_val`, `ω` y `k` no tienen unidad temporal | — |
| P-31 | la premisa PoW de la introducción no tiene cita | — |
| P-32 | `admit` usa siempre `latestEpoch()` e invalida proofs en vuelo | `T1-M1` |
| P-33 | el circuito no impone `T ∈ [0,1]` (`ENTRY_BITS = 60`) | — |
| P-34 | el slash cross-chain se ejecuta sobre la palabra del `NOTIFIER` | `L5` |
| P-35 | la frontera de detección no es Kesten–Stigum y sólo se probó a 10× | `L2`+`L3` |
| P-36 | bibliografía: Bauer–Jost mal citado (CPAM 2012 → CAG 2013) | `T1-M4` |
| P-37 | la permutación Poseidon usa `state[1]` (rate 2) | — |
| P-38 | la prueba de admisión publica el statement completo: sin ZK | — |
| P-39 | el `slashAuthority` de Fuji es una EOA y el rol es inmutable | — |
| P-40 | el despliegue de Fuji es anterior a M-15 (`sourceChainId()`) | — |
| B-1 | `bindManager` → dirección en el constructor | `T1-M1` |
| B-2 | escribir `DeployFujiPhase1.s.sol` | — |
| B-3 | escribir `DeployBurnSink.s.sol` | — |
| B-4 | cola de salida / retardo de retirada | `T1-M2` |
| B-5 | comparar `token.decimals()` en el script de despliegue | `T1-M1` |
| B-6 | slash de liveness con token pausable/blacklisted | — |
| B-7 | el docstring de `DeployCommon` llama «public, valueless» a anvil | `T1-M1` |
| B-8 | extender el gate (antes `V-8`) | `T1-M4` |
| B-9 | `SafeForkTest` se salta sin `FUJI_RPC_URL`: documentado y ejecutado con RPC 2026-12-17 (suite 355/0/0 con RPC; 354/0/1 offline) | `L5` |
| B-10 | getter de `MAX_NORM` | `T1-M4` |
| R5-1 | el fondo del árbol keccak no coincidía entre contrato y data layer (`§3.7`) | `L5` — libre, cerrado 2026-10-28 |
| R5-2 | el fixture duplicaba el nodo impar en vez de promocionarlo (`§3.7`) | `L5` — libre, cerrado 2026-10-28 |

Notas que no caben en una celda:

1. **P-08 está cerrado en el árbol y ya no es precondición bloqueante de `G3`.**
   Decisión 7 de `team1-reserved-work.md` §6 (2026-11-02): salió de `T1-M1` y el
   arreglo se aplicó el mismo día —`_nonDegenerate` en el constructor, +14 líneas—
   porque una ceremonia que instale un verifier nuevo sobre este contrato
   instalaría igual la aceptación de clave degenerada, y ese riesgo se cierra en
   el instalador, no en el circuito. Las cinco familias siguen citadas en
   `docs/audit/p08-degenerate-keys.md` §3 y el test de regresión ya no se salta:
   `P08DegenerateKey` mide 13 verdes, la suite 340/0/1. Lo que queda **no** es la
   corrección: es el **re-anclaje**, que no entra antes del merge de `v0.2.3`.
2. **El verificador que está en Fuji no es vulnerable a `P-08`, y no por el
   arreglo.** La clave que tiene instalada —`Groth16Verifier`
   `0x125f2054EaCFbd9e34F991cF7A437b3dC95E3eCa`, instalada en
   `executeVerifierChange()` (`tx=0x9380173…7c987`, bloque 60067820, 2026-10-26)—
   es la clave de desarrollo de `test/fixtures/M4dGroth16Fixtures.sol`. Ese fixture
   pasa `test_P08_theTwoShippedKeysUseNoIdentityAndBindEveryWord`: ningún punto en
   el infinito y los cuatro inputs atados, o sea **no degenerada** — y una clave no
   degenerada no se ve afectada por el defecto. Lo que sí es cierto, y hay que
   decirlo junto: el **bytecode desplegado es el de antes del arreglo**, y eso ya
   no es una inferencia.

   **Medido el 2026-11-03.** El runtime on-chain, leído con
   `cast code … --block 60067820`, mide **5517 B** y coincide **byte a byte** con
   el que produce `30e9879` (2026-10-22, el último commit que tocó el contrato antes
   de este diff) compilado con `solc 0.8.33`, `evm_version = cancun` y
   `optimizer = false`, que es lo que dice el `foundry.toml` de ese commit: 5464 B
   de lógica más 53 B de CBOR, con **metadatos idénticos** —y los metadatos
   incluyen los hashes de las fuentes y sus rutas, así que coinciden fuentes y
   settings— y una sola diferencia enmascarada: `VERIFYING_KEY_DIGEST`
   (`immutableReferences` → offset 590, 32 B), que el artefacto lleva en ceros
   porque lo rellena el constructor. On-chain vale
   `0x018ce1b832c244ea2697e03f964c5f7e393bd88e2624ad6cd72de5a9dd3a319d`, el
   `KEY_DIGEST` del fixture y el mismo digest del evento `VerifyingKeyInstalled` del
   despliegue. La comparación la hace
   `scripts/compare_deployed_code.py`, que recorta el CBOR y enmascara los
   `immutable` en vez de comparar hex a ojo.

   La cadena, leída de nuevo, cuadra con el transcript en las tres transacciones:
   `deploy` `0xa4c0760b…59a3fb` (bloque 59962296, `status=1`, gas 2273291,
   `contractAddress` = el verifier); `propose` `0x184a8e6e…96eff7` (bloque 59962546,
   `status=1`, `VerifierProposed(address,uint64)` con `eta=1793035395`);
   `execute` `0x93801738…7c987` (bloque 60067820, `transactionIndex 0` y **única
   transacción del bloque**, `status=1`, gas 50967, de `0x12458CD5…635bb` al
   registry, evento `VerifierChanged(previous=0x0, next=0x125f2054…)`). El cambio se
   ve en el estado: `registry.verifier()` es `0x0` en el bloque 60067819 y el
   verifier en el 60067820, con `pendingVerifier` y `verifierChangeEta` ya puestos
   en el bloque anterior; el `eta` es 4471 s anterior al timestamp del bloque, por
   encima de los 172800 s de `CHANGE_DELAY`. `verifyingKeyDigest()` leído ahora
   sigue devolviendo `0x018ce1b8…a319d` y `numPublicInputs()` devuelve 4.

   Es decir: `_nonDegenerate` **no** está activo en cadena, porque el runtime es
   exactamente el de `30e9879`, y no hace falta que lo esté mientras la clave
   instalada sea la de M4d. Cualquier otra clave —la de una ceremonia, la de otro
   circuito— pide **desplegar otro verifier y rotarlo**
   (`proposeVerifier` / `executeVerifierChange`), o sea **`T1-M3`**: `_vk` no tiene
   escritor, así que la clave del contrato desplegado no se puede cambiar sin
   desplegar otro. Que el redeploy use el contrato arreglado es la razón por la que
   `T1-M3` va después de este cambio y no antes.
3. **P-12 tiene dos trabajos**: el memo de opciones (`L1`, sin tocar código) y la
   implementación de la opción elegida (`T1-M2`). `L1` cierra con una recomendación,
   no con un cambio.
4. **P-21 es el gemelo de paper de P-12** y estaba huérfano. Va en `L1` junto al
   memo, porque un memo que no dice qué se puede seguir afirmando en §7.5 no ha
   terminado.
5. **`L2` depende de `T1-M4`.** Sustituir el `[CONJECTURE]` de `main.tex:796` exige
   citar el resultado de BBP, y la bibliografía es `P-36` = `T1-M4`. Un carril libre
   que se bloquea a sí mismo no es libre: se declara bloqueado.
6. **`L2` no es `θ_r`.** El `[CONJECTURE]` es la frontera de detección (§7,
   `P-35`); `Θ_r` (`main.tex:471`) es el umbral de norma para admisión. Son dos
   símbolos distintos y el argumento de uno no sustituye al otro.
7. **`B-8` y `B-10` no son «libres» por ser pequeños**: tocan el gate y el
   contrato, así que son re-seal-gated tanto como los ítems grandes.
8. **`R5-1` era precondición de la opción (b) de `P-12`, y ya está cumplida.**
   Sin unificar el fondo del árbol, cualquier prueba de inclusión on-chain rechazaba
   la prueba honesta, y la remediación 1 del audit es exactamente esa prueba. Gana la
   regla del contrato (`keccak256(leaf)` en el fondo) porque el contrato está
   desplegado; `R5-2` se arregló en el mismo movimiento, en el helper de test, y el
   tensor del data layer es ahora su vector cruzado. Queda como precondición
   *cumplida*, no como pendiente: la opción (b) sigue necesitando ventana, bond y
   ruta de pago (`P-18`).
9. **El carril reservado se nombra por el hito que lo paga** (`T1-M1`…`T1-M4`),
   no por un ordinal interno: un carril sin pagador no se puede auditar, y las
   etiquetas `R1`…`R4` de la primera versión sobrevivieron justo hasta que se
   envió la solicitud.

## 5. Cómo se actualiza

- Una fila por ítem. Sin columna de estado: el estado vive en la fuente y aquí se
  duplicaría con deriva.
- Un ID nuevo se toma del final de su serie; no se reutiliza un número libre.
- Renumerar exige dos cosas: fila en §3 y mapa viejo→nuevo, como `:805-821`.
- Un carril vacío (`—`) no se rellena sin decidir antes si el ítem lo paga `G` o
  el trabajo propio. La lista de 15 ítems «reservados» que no coincidía con lo
  financiado es el motivo de que esta columna exista.
- Este fichero no se sella. Si algún día se sella, cada reasignación de carril
  pedirá re-sellar el depósito, y el registro dejará de actualizarse.
- Las correcciones de `docs/paper/main.tex` que esperan a v0.2.3 **no** son ítems
  de este registro: viven en `docs/paper/releases/v0.2.3-errata.md`, cada una con
  su medida. La primera es `E-01` (2026-10-28): el paper llama «desplegada» a la
  cifra de gas de V3 (286,144) cuando la clave instalada es la de M4d (306,253 en
  frío, medido el 2026-10-28), y una clave de tres inputs ya no puede instalarse
  (`PublicInputsMismatch(3, 4)`). Aplicarla es editar `main.tex` y re-sellar; desde
  el 2026-10-28 eso es **carril libre y autofinanciado**, no reservado: v0.2.3 sale
  con o sin la mini beca, y `T1-M4` conserva sólo `P-20` y `P-36`
  (`team1-reserved-work.md` §6, decisión 6). **Aplicada en `wip/v0.2.3` el
  2026-10-29** (sello `R-17`, PDF `diamond-framework-2026-10-29.pdf`, checklist de
  depósito preparado): la rama no está fusionada y el depósito no está hecho, así
  que lo que sigue abierto es la decisión del owner, no el trabajo. `R-18`
  (2026-10-30) cerró el hueco que `E-01` dejaba: cada cifra de gas lleva ahora su
  clave, la fecha (`2026-10-20`) y el commit (`70f225c`) de la medición, más el
  `PublicInputsMismatch(3, 4)` que hace ininstalable la clave de V3, sin mover
  ninguna cifra (root `6fe5884b…`, PDF de 601340 B). `main.tex` y
  `claim-registry.csv` quedan **congelados** en ese sello: tocarlos pide otro root.
  **`E-02` — aplicado en el README el 2026-11-03; el paper no se toca.** Primo de
  `E-01`, pero sobre la *etiqueta del circuito* en vez de sobre la de la clave:
  `94,438` restricciones y `3.9 s` son de **V3**, y el circuito que el registry
  instala es **M4d** (4,827 restricciones, 4 inputs públicos, `ic = 5`). Barrido
  del 2026-11-02 con `grep -rn '94,438'` y `grep -rn '3.9'`:

  | Sitio | Apariciones | ¿Atribuida a V3? |
  |---|---|---|
  | `docs/paper/main.tex` | 8 (`43`, `537`, `551`, `555`, `591`, `612`, `1351`, `1505`) | **sí, las ocho**; `555` añade que V3 «ya no es el statement que el manager acepta» |
  | `README.md` | 1 (`:84`, la única fila de ZK) | sí («V3/Groth16»), pero **no** decía cuál es el circuito instalado y `4,827` no aparecía en el README |
  | `docs/grants/*.md` | 0 | — |
  | `src/zk/README.md` | 3 (`40`, `43`, `171`) | sí (M4b/V3), con M4d en su propia fila `46` sin cifra de restricciones |

  `4,827` sólo aparece en `docs/audit/audit-2026-10-20-in-progress.md:119`, en
  `docs/architecture/implementation-plan.md:1355` y `:1391` —donde `:1391` dice
  expresamente «V3's 94,438 is the commitment circuit»— y en los documentos de
  `R6-37`. Es decir: el paper está etiquetado, el plan de arquitectura también, y
  **la fila del README era lo ambiguo**: quien la leyera podía concluir que el
  verifier desplegado corre un circuito de 94k restricciones.

  Lo ambiguo dejó de serlo: `README.md:84` dice ahora, en la misma fila, «the
  circuit installed in the Fuji registry is M4d: 4,827 constraints, four public
  inputs (ic = 5)», sin mover ninguna de las cifras de V3. Es **una línea** y no
  entra en el registro de erratas porque no corrige ninguna afirmación falsa: le
  falta el sujeto a una que era cierta. Queda abierto sólo lo que no es redacción
  de esta rama: (i) el **paper** sigue congelado por el sello `R-18`, y como sus
  ocho apariciones ya atribuyen las cifras a V3 y `555` dice que V3 no es el
  statement aceptado, no hay errata que reparar —tocarlo pediría otro root y no
  compra nada—; y (ii) la fila `46` de `src/zk/README.md` sigue sin cifra de
  restricciones para M4d, que es cosmético y del mismo carril de documentación.

## 6. Serie R7 — revisión de la metodología (2026-11-26)

Revisión externa del informe de metodología. Una fila por afirmación; `A` = error
o conclusión que cambia una decisión, `B` = imprecisión/desfase/matiz, `C` =
juicio o prioridad no verificable como hecho.

| ID | Afirmación triada | Veredicto | Clase | Carril |
|---|---|---|---|---|
| R7-01 | Diagnóstico central: reproducible por el autor ≠ verificable por un tercero | confirmado | A | libre (lenguaje) |
| R7-02 | Cambiar `Verified` por «reproduced by the author» en README; paper en la próxima | confirmado | B | libre; paper re-seal |
| R7-03 | La deriva de metadatos Zenodo ya ocurrió; `deposit-check` la detecta | confirmado | A | libre |
| R7-04 | El CI no re-ejecuta los scripts; `run_all` + lock es la mejora útil | confirmado | A | libre |
| R7-05 | El ancla no sella el código: HEAD en `audit_manifest`, pero no en el root | confirmado | B | re-seal |
| R7-06 | Borrar filas no es invisible: registro sellado; falta mínimo en G4 | confirmado | A | B-8 (T1-M4) |
| R7-07 | «1.064 vs 33» compara ocurrencias con claims; retirar la métrica | confirmado | A | libre (texto) |
| R7-08 | El gas no necesita `n_runs`; EVM es determinista | confirmado | B | sin cambio |
| R7-09 | Independencia 0/5 demasiado duro: hay cruces internos | confirmado | B | sin cambio |
| R7-10 | «G2 cuenta README; G3 compara salidas» | refutado | B | sin cambio |
| R7-11 | R6 añade tres workflows, lock y SBOM | confirmado (local) | B | R6 libre |
| R7-12 | Contradicción: «no más guardas» frente a P0 `run_manifest`/G12/G13 | confirmado | A | B-8 |
| R7-13 | Las cifras del kit externo (no incluido en el repo) no son estándar; no adoptarlas sin revisión | confirmado | A | libre |
| R7-14 | Hacer ya: `deposit-check`, CI `run_all`, README, `gitleaks`/`pip-audit` | confirmado | B | libre |
| R7-15 | Agrupar en re-anclaje: sha256 scripts/lock/entorno, mínimo, G12 | confirmado | B | B-8 / re-seal |
| R7-16 | Aplazar reimplementación XL, pre-registro, FWER, doble raíz | confirmado | C | libre |
| R7-17 | Prioridad: P-12, statement, ceremonia, triaje de seguridad | confirmado | C | T1-M1/M2 |
| R7-18 | Los puntajes 2,0 → 4,4 no tienen respaldo | confirmado | B | sin cambio |
| R7-19 | «El CI no corre Foundry/Rust» | desfasado | B | R6 local |
| R7-20 | R6 no está empujada | confirmado | B | n/a |
| R7-21 | La evidencia de G3 compara 35, no 38 | confirmado | A | libre (log); arreglo re-seal |

El kit de medida de R7 es **externo, no incluido en el repo**: no se cita su
ruta ni su nombre, y sus cifras no se adoptan como estándar del repo. Las
rutas absolutas que aparecen en logs de evidencia históricos son salida de
máquina y se conservan como evidencia; no son secretos ni parte del kit.

**B-8 (decisión 2026-11-26).** Se cierra por `ci-foundry.yml`, no ampliando el
gate; la certificación de `SlitherTriage` y `P08DegenerateKey` es del workflow.
La fila `T1-M4` de §4 se conserva como registro del carril reservado, no como
trabajo pendiente de gate.

### 6.1 Puntos de re-anclaje agrupados (próxima versión del paper)

Nada de esto se toca ahora. Van juntos en el próximo re-anclaje:

1. `main.tex:1346` y `:1542`: `Verified` / «every claim» — alinear el lenguaje con
   «reproduced by the author» (el README ya lo dice; el paper está sellado).
2. Lista de `sha256` de los 38 scripts del catálogo, `verification/requirements.lock`
   y versiones del entorno, sellada en un `run_manifest` (hoy los scripts no están
   hasheados uno a uno; el `audit_manifest` incluye el HEAD `d07a658`, pero no está
   en los 11 pares).
3. Mínimo de filas del `claim-registry.csv` en G4 (hoy `Orphan=0` no tiene
   denominador; el registro sí está sellado, así que borrar filas mueve el root).
4. `G12`: que el gate compruebe que `anchor_root.sha256.ots` corresponde al root
   actual (hoy el OTS se comprueba a mano).
5. G3 35/38: **auditado 2026-12-17**. Las tres salidas no comparadas
   (`m05_attack_model.py`, `read_fuji_gas.py`, `measure_block_time.py`) se
   re-ejecutaron en un clon limpio y coinciden byte a byte con
   `verification/baseline_verified/`; no hay drift. La limitación es del
   historial/arnés: `G3` solo cuenta `DRIFT` y el log conserva 35/38. La
   declaración ya está en `verification/README.md`. **2026-12-17:** opción 2
   implementada en la rama (`run_all.sh --compare`, G3 exige
   `COMPARED 38 DIFFERENCES 0`, corrida completa 38/38 con 0 diferencias);
   el re-anclaje queda pendiente en P5. Plan:
   `docs/audit/evidence/2026-12-17-determinism-p5-plan.md`.

Fuera del re-anclaje, ya en carril libre: `deposit_check.py`, el lenguaje del
README, el job de CI que re-ejecuta la suite y los escáneres informativos.
