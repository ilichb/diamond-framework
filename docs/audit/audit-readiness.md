# Audit readiness — siete criterios medibles

Borrador de R6-37. HEAD `47302e2`, 2026-11-02. Alcance: `integrations/avalanche`
y `verification/`. El ancla sellada no se toca.

**Lo que este documento no es.** No es un informe de auditoría, no hay auditor
externo, y no hay ceremonia de trusted setup. Es el estado de una lista de
comprobaciones, cada una con el comando que la mide y el valor que da hoy — para
que un auditor pueda empezar por lo que falta en vez de por lo que ya está, y
para que nadie confunda «preparado» con «auditado».

`P-08` **está corregido en el árbol** desde el 2026-11-02 (decisión 7 de
`docs/grants/team1-reserved-work.md` §6), sin commit y sin re-anclaje: el cambio
entra en el re-anclaje único que espera al merge de `v0.2.3`. Las cifras de §2.3
y §2.4 son de después de aplicarlo.

## 1. Los siete criterios

Los cuatro primeros (C1–C4) son los que nombra el pedido del owner: tabla de
triaje de Slither, análisis matemático de `P-08` con arreglo mínimo y test de
regresión, viabilidad de la ceremonia contra el circuito real, y este mismo
documento. C5–C7 son la parte «medible» de ese pedido y el orden es de esta
ronda: si el owner numera distinto, esta tabla es la correspondencia.

| # | Criterio | Cómo se mide | Valor de hoy |
|---|---|---|---|
| C1 | **Triaje completo de Slither**: cada hallazgo Medium/High con veredicto motivado y un test que lo decide | `docs/audit/static-analysis-findings.md` §2.2 (conteo) + §5.1 (tabla) + `test/SlitherTriage.t.sol` | **8/8** con veredicto; **11/11** tests verdes; 0 correcciones aplicadas, 0 `slither-disable` añadidos |
| C2 | **Análisis matemático de `P-08`**: la clase entera, no el ejemplo | `docs/audit/p08-degenerate-keys.md` §2 (derivación) y §3 (cinco familias) | Definición + dos familias necesarias y suficientes, **5/5 ejecutadas** |
| C3 | **Arreglo mínimo propuesto, con efecto medido** | `p08-degenerate-keys.md` §4 (diff) y §4.1 (estado) | **+14 líneas** de código, 1 sitio de llamada; **aplicado el 2026-11-02**: suite 335/0/1 y `verify`/`verifyThreshold` con el **mismo** gas que antes (234,284 / 306,253 cold, 247,211 warm); con los cinco tests de posición del 2026-11-03, `340/0/1` |
| C4 | **Test de regresión que falla hoy y pasa con el arreglo** | `forge test --match-path test/P08DegenerateKey.t.sol` | **13/13 verdes**, sin gate: `test_P08_theConstructorRefusesEveryDegenerateKey` fallaba antes del arreglo y pasa ahora; cada uno de los dos debilitamientos de §4.2 lo detecta un test nuevo (**11/13** en ambos casos, con el de clase entre los dos rojos). El gate `P08_RED` y su `skip` ya no existen |
| C5 | **Viabilidad de la ceremonia evaluada contra el circuito real** (§4) | `src/zk` + `docs/audit/p08-degenerate-keys.md` §5 + §4 de este documento | Ruta arkworks: **sí**, y es la que ya se usó (1 contribuyente sembrado). Ruta circom/snarkjs: **no** — no hay circuito circom, ni `.r1cs`, ni `.ptau`, ni `snarkjs` instalado |
| C6 | **Reproducibilidad verificada de la evidencia numérica** | `verification/run_all.sh` re-corrido a `/var/tmp/r6-37/verify-run` y comparado con `verification/baseline_verified` | 38 scripts, **38 exit 0**, **0** derivas de contenido; 2 salidas escriben en ruta fija (ver §2.6) |
| C7 | **Estado declarado sin sobreafirmar**: lo que falta, dicho como falta | este documento §5 + `open-items.md` (clases A/B/C) | Clase `B` = 0 filas; `P-08` corregido en el árbol y pendiente sólo del re-anclaje; 0 afirmaciones de seguridad sobre la clave de desarrollo |

## 2. Detalle por criterio

### 2.1 C1 — triaje de Slither

El conteo vive en `static-analysis-findings.md` §2.2 y las cifras se midieron con
el workflow del repositorio: **8** hallazgos Medium/High (2 ×
`reentrancy-balance`, 1 × `reentrancy-no-eth`, 4 × `uninitialized-local`, 1 ×
`unused-return`). §5.1 les da veredicto uno a uno y nombra el test que lo decide.

```bash
cd integrations/avalanche && forge test --match-path test/SlitherTriage.t.sol
# 11 passed; 0 failed; 0 skipped
```

Los contratos acusados son los reales (vault, manager, registry, endpoint,
verifier); el único doble es el adversario, `test/mocks/AttackToken.sol`. El
triaje **no** aplica correcciones: eso es lo que lo hace útil como documento de
decisión y lo que lo deja re-corrible sin ruido (los dos `reentrancy-balance`
volverán a aparecer, y deben).

### 2.2 C2 — el análisis de `P-08`

`p08-degenerate-keys.md` §2 no argumenta sobre el ejemplo conocido (la clave de
sólo identidades) sino sobre la ecuación: una clave es degenerada si
`a'·b' + s(vk_x)·g' = 0` para todo statement, y hay exactamente dos formas de
conseguirlo. Las cinco familias ejecutadas en §3 son las que salen de esa
ecuación, no una lista de ejemplos:

| Familia | Clave | Por qué aceptaba todo | Regla que la cierra |
|---|---|---|---|
| A | `α = O`, `γ = O` | `n == 0`: ningún par llega al precompile | 1 (`alpha1`) |
| B | `α = O`, todo `ic = O` | ídem, y `vk_x = O` siempre | 1 y 2 |
| C | `β = O`, todo `ic = O` | `e(α,β) = 1` y `vk_x = O` | 1 (`beta2`) |
| D | `α = G1`, `β = γ = δ = G2`, `ic[0] = -G1`, `ic[1..] = O` | `e(α,β)·e(vk_x,γ) = 1` **sin ninguna identidad** | 2 (`ic[1..]`) |
| E | una sola `ic` en el infinito | un word no queda atado; la prueba es real | 2 (`ic[1..]`) |

De ahí sale lo que el triaje de §5.4 no podía dar: «rechazar la identidad» cierra
A, B y C y **no** cierra D ni E — en D la clave no tiene ningún punto en el
infinito fuera de `ic[1..]`, y `pushPair` descarta el par identidad en vez de
rechazarlo, así que `_wellFormed` nunca mira el valor que hace degenerada la
clave. La regla que falta no es «ningún punto es el infinito» sino «ningún
`ic[i]` con `i ≥ 1` es el infinito», es decir: cada word del statement tiene que
estar atado por algo.

### 2.3 C3 — el arreglo, aplicado y medido

El diff completo está en `p08-degenerate-keys.md` §4 y el estado en §4.1. Se
aplicó **en el árbol** el 2026-11-02, después de la decisión 7 de
`docs/grants/team1-reserved-work.md` §6 (`P-08` sale de `T1-M1`), y las cifras
son medidas, no estimadas:

- `test/P08DegenerateKey.t.sol`: **13 passed**, 0 skipped (antes del arreglo: 6
  passed + 1 skipped, con el séptimo gateado; los cinco últimos, de posición y de
  mutación, son del 2026-11-03 y no tocan el contrato);
- la suite completa pasa de `333/0/2` a **`335/0/1`**, y con los cinco tests de
  posición a **`340/0/1`**; el único skip es
  `SafeFork` sin `FUJI_RPC_URL`;
- el gas **no** se mueve: `verify` 234,284; `verifyThreshold` 306,253 cold /
  247,211 warm, antes y después. El chequeo vive en el constructor.

Lo que **no** se ha hecho, y por qué: no hay commit, no hay push y no hay
re-anclaje. El cambio entra en el re-anclaje único, que espera al merge de
`v0.2.3`; el depósito sellado sigue describiendo el `HEAD` anterior, y el gate
mide 11/11 porque `Groth16Verifier.sol` no está en `anchor_root.sha256`. Aplicar
sin sellar es lo que el owner autorizó; sellar por mi cuenta no lo está.

### 2.4 C4 — el test de regresión

`test/P08DegenerateKey.t.sol` tiene ocho tests, todos verdes:

```bash
cd integrations/avalanche
forge test --match-path test/P08DegenerateKey.t.sol    # 13 passed; 0 failed; 0 skipped
```

Cinco caracterizan las familias A–E (afirman el rechazo), uno es el control
positivo —la misma clave de E con el compromiso que falta puesto **vuelve a
instalar**, para que un `_nonDegenerate` que rechazara toda clave de cuatro
inputs no pasara la batería—, uno comprueba que las dos claves del árbol (M4b y
M4d, incluida la real) siguen instalándose, y el octavo es la aserción de clase:
`test_P08_theConstructorRefusesEveryDegenerateKey`, que es exactamente el test que
fallaba antes del arreglo (`FAIL: next call did not revert as expected`) y pasa
ahora. El gate `P08_RED` + `vm.skip` que lo escondía se ha retirado: un test que
afirma el comportamiento correcto puede estar verde en este árbol porque el
comportamiento **es** correcto, y esconderlo habría dejado la suite midiendo el
estado anterior a la corrección.

### 2.5 C5 — la ceremonia

Resumen aquí; el detalle y las cifras, en §4.

- El circuito **existe** y es el real: `src/zk`, Rust + arkworks, M4d con 4
  inputs públicos, `ic = 5`, Merkle de profundidad 9 (512 hojas: 500 reales, 12
  de relleno).
- El **transporte** de la clave a Solidity existe y está probado: `m4d_fixture.sh`
  emite `test/fixtures/M4dGroth16Fixtures.sol`, y `M4dRealKey.t.sol` (11 tests)
  comprueba que el digest que calcula Rust coincide con el que calcula el
  contrato, que la prueba real verifica, y que el registry la acepta extremo a
  extremo. O sea: la compatibilidad de bytes **no** es un riesgo abierto, es una
  medición.
- La **multiparte** no existe: `setup` es arkworks con `SETUP_SEED` comprometido
  y un solo contribuyente, es decir, una clave de desarrollo con la basura tóxica
  publicada. Eso no es una ceremonia y no se presenta como tal.

### 2.6 C6 — reproducibilidad de la evidencia

`verification/run_all.sh` re-corrido con la venv en el PATH, salida a
`/var/tmp/r6-37/verify-run`, y `diff -rq` contra `verification/baseline_verified`:

| Medición | Valor |
|---|---|
| scripts ejecutados | 38 |
| exit codes ≠ 0 | **0** |
| salidas con contenido idéntico al baseline | **38/38** |
| diferencias en `manifest.txt` | sólo la columna de tiempo (`runtime_s`), que es de reloj |
| diferencias en `output_manifest.txt` | sólo el prefijo de ruta (`/var/tmp/...` vs `verification/baseline_verified/...`) |

Dos salvedades, ambas del arnés y no del contenido:

1. `verification/fuji/read_fuji_gas.py:45` y `measure_block_time.py:59` fijan
   `OUT_FILE = REPO_ROOT/verification/baseline_verified/fuji_{gas,block_time}_output.txt`
   en duro, así que **escriben dentro del baseline mire donde mire el `OUT_DIR`**.
   No es un descuido escondido: la cabecera de `run_all.sh` lo documenta
   («both write a copy of their table to verification/baseline_verified/»). La
   consecuencia práctica es que un re-run **reescribe dos ficheros del directorio
   sellado**; medido, con bytes idénticos (444 B y 236 B; el trackeado queda
   `git`-limpio y el otro está en `.gitignore:72`). Quien reproduzca esto debe
   saber que el baseline no es de sólo lectura durante la corrida.
2. `run_all.sh` escribe `verification/output_manifest.txt`, que está
   **trackeado**, con las rutas del `OUT_DIR` que se le pasó. Con un `OUT_DIR`
   fuera del repo, el fichero queda modificado con rutas de `/var/tmp`; se
   restauró con `git checkout -- verification/output_manifest.txt`. Hay que
   hacerlo antes de commitear, o el manifiesto deja de describir el baseline.


### 2.7 C7 — lo que falta, dicho como falta

- **No hay auditoría externa.** El repositorio tiene informes propios
  (`docs/audit/*`), no un tercero.
- **No hay ceremonia.** La clave instalable es de desarrollo; §4 dice qué haría
  falta y qué no.
- **`P-08` está corregido en el árbol** desde el 2026-11-02, y lo que queda es el
  **re-anclaje**, no la corrección: el depósito sellado sigue describiendo el
  `HEAD` anterior hasta que el cambio entre en el re-anclaje único que espera al
  merge de `v0.2.3`. Un despliegue que instale la clave de este árbol ya no puede
  instalar una degenerada, y eso lo decide un test, no esta frase.
- **Una asunción de despliegue** queda abierta y no como fila nueva: el token del
  vault se fija en el constructor y no es hostil (§3, fila 2b). Su sitio es la
  cabecera de `AVIPStakeVault`, y escribirla toca un contrato.
- **`B-8`** se cierra por CI, no por el gate (decisión 2026-11-26): el gate no
  corre `SlitherTriage` ni `P08DegenerateKey`, y no se amplía para hacerlo. El
  verde de los dos lo certifica `ci-foundry.yml`
  (`.github/workflows/ci-foundry.yml:62`, `forge test` sobre
  `integrations/avalanche`, más `forge fmt --check` y `forge lint`), no el gate.
  Quien cite el gate como garantía de estos dos está citando el archivo
  equivocado.

## 3. La tabla entregable: los ocho hallazgos

Resumen de `static-analysis-findings.md` §5.1, con la columna que un auditor
necesita para no tener que abrir el triaje entero: el test que decide cada fila.

| # | Detector | Dónde | Veredicto | Test que lo decide |
|---|---|---|---|---|
| 1 | `reentrancy-balance` (High) | `AVIPStakeVault._transferOut` | **refutado**: el asiento se escribe antes de la llamada externa; el `withdraw` reentrante encuentra estado final y revierte | `transferOut_aReentrantTransferCannotTakeTheEscrowTwice`, `transferOut_aReentrantSlashCannotOpenTheManagersDoor` |
| 2 | `reentrancy-balance` (High) | `AVIPStakeVault._pullTo` | **refutado** como robo; **residual de conservación** acotado al propio token (§3.1) | `pullTo_aReentrantDepositIsCaughtByTheDeltaCheck`, `pullTo_aCompensatingBurnBreaksConservationOnlyForTheToken`, `pullTo_aReentrantFeeChargeCannotBePushedOntoAnybodyElse` |
| 3 | `reentrancy-no-eth` (Medium) | `AVIPMessageEndpoint._send` | **refutado**: el nonce se consume antes de la llamada y el frame que revierte lo devuelve | `send_aReentrantSendGetsAFreshNonceInsteadOfARepeatedOne`, `send_aMessengerThatRevertsRollsTheNonceBack` |
| 4-5 | `uninitialized-local` | `Groth16Verifier._wellFormed` (`pairs`, `n`) | **refutado**: `n` arranca en cero por regla del lenguaje, se vacía por lote y no se salta ninguna entrada de `ic` | `wellFormed_checksEveryIcEntryIncludingTheLaterBatches`, `wellFormed_theAllIdentityKeyIsRefused` |
| 6-7 | `uninitialized-local` | `Groth16Verifier.verify` (`pairs`, `n`) | **refutado**: los cuatro pares se cuentan; quitar uno cambia el veredicto | `verify_theAccumulatorStartsEmptyAndAllFourPairsAreCounted` |
| 8 | `unused-return` (Medium) | `Groth16Verifier._accepted` | **refutado**: el booleano descartado es el **producto** del emparejamiento, no un veredicto; exigirlo rechazaría claves válidas | `accepted_theDiscardedValueIsTheProductNotTheVerdict` |

Ninguna de las ocho pide corrección por sí misma. Lo que el triaje **sí** destapó
es un noveno asunto que no venía de §2.2 y ya estaba abierto: `P-08`, reproducido
en el árbol actual por el test 4-5 al empujar el acumulador con una clave de sólo
identidades. Su análisis es `p08-degenerate-keys.md`; su arreglo, §2.3 de aquí; su
estado, `p08-degenerate-keys.md` §4.1: aplicado el 2026-11-02, pendiente sólo del
re-anclaje.

### 3.1 Las dos filas de `reentrancy-balance`, desglosadas

| | `_transferOut` | `_pullTo` |
|---|---|---|
| **Cerradura** | ninguna, y no hace falta: **CEI por orden de sentencias** (saldo y contador se escriben antes del `transfer`) | ninguna: la cerradura es el **delta exacto** (`InexactTransfer(expected, got)`), no un `nonReentrant` |
| **Contabilidad** | por estado propio (`heldUnits` / `totalEscrowedUnits`) escrito antes de la llamada | por **delta de balance medido** alrededor de la llamada, no por el valor de retorno del token |
| **Tokens aceptados** | cualquiera que implemente el ERC-20 mínimo (`IERC20Minimal`), fijado en el constructor y sin setter | ídem |
| **Residual** | ninguno medido | un token que reentra **y quema desde el vault** fabrica el delta: `totalEscrowedUnits` (150) > `heldUnits` (100). No alcanza el escrow de un tercero; el único saldo que no se puede honrar es el que el token se acreditó a sí mismo |

El residual se trata como **asunción de despliegue** («el token del vault no es
hostil»), no como fila nueva: escribirla en la cabecera del contrato toca un
contrato, y eso pide el re-anclaje único. Queda anotada aquí y en §5.2 del
triaje.

## 4. La ceremonia: viabilidad contra el circuito real

`R6-29` (`open-items.md`) fija el orden: `P-08` → decisión de `P-12` → circuito
congelado → `G3`. El primer eslabón ya no bloquea nada (aplicado el 2026-11-02,
§2.3). Esto es lo que se puede decir hoy sobre `G3` con el circuito que hay,
medido, y lo que falta para ejecutarlo.

### 4.1 Lo que existe

| Pieza | Estado | Dónde |
|---|---|---|
| Circuito de admisión (M4d) | **existe**, 4,827 constraints, 4 inputs públicos (`ic = 5`), Merkle de profundidad 9 | `src/zk`, Rust + arkworks (`=0.6.0`/`=5.0.0`/`=4.1.3`/`=3.0.0`, `Cargo.lock` comprometido) |
| `setup` / `prove` | existen y son **reproducibles por semilla** (`SETUP_SEED`, `PROOF_SEED`), no por ceremonia | `src/zk/src/m4d_fixture.rs`; `Cargo.lock` fijo |
| Transporte clave → Solidity | existe: emite el fixture y lo formatea | `src/zk/scripts/m4d_fixture.sh` → `test/fixtures/M4dGroth16Fixtures.sol` |
| Compatibilidad de bytes | **medida**, no supuesta: el digest de Rust coincide con `verifyingKeyDigest()`, la prueba real verifica, y el registry la acepta extremo a extremo | `test/M4dRealKey.t.sol` (11 tests, verdes) |
| Coste on-chain con 5 `ic` | `verify` **234,284** gas; `verifyThreshold` **306,253** frío / **247,211** caliente (el plan presupuestó 306,275; la diferencia está explicada en la evidencia) | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md`, `M4dRealKey.t.sol` |
| MPC / ceremonia multiparte | **no existe** | — |

**Consecuencia útil**: el riesgo «la clave que salga de la ceremonia no encaje en
`Groth16Verifier.sol`» está cerrado. No hay que re-validar la ABI, ni el orden
`(c0, c1)` de G2, ni el tamaño del digest: la ruta clave → fixture → contrato ya
se ejercita en cada `forge test`. Lo que falta es la parte que ese camino no
toca, la **generación multiparte**.

### 4.2 Las dos rutas, y su veredicto

**(a) circom + snarkjs.** Necesitaría: el circuito re-escrito en circom, el
`.r1cs` exportado, un `.ptau` de fase 1 y `snarkjs`. Medido en este árbol:

```text
find . -name '*.circom' -o -name '*.r1cs' -o -name '*.zkey' -o -name '*.ptau' -o -name '*.wtns'
# (sin resultados)
command -v circom snarkjs   # NO, NO   (node y cargo sí están)
```

Cero piezas de las cuatro. Y no es sólo instalarlas: el circuito actual es
arkworks, así que la ruta circom **re-implementa el circuito** (Poseidon, el
Merkle, los rangos) y luego hay que re-probar que los dos circuitos prueban lo
mismo. Eso es trabajo de meses y un cambio de artefacto, no una ceremonia.
Dimensionamiento, por si se decide: 4,827 constraints + 5 ≈ 4,832 ≤ 2^13 = 8,192,
así que un ptau de **2^13** basta para el circuito de admisión (el V3 global,
94,438, retirado como statement, pediría 2^17).

**(b) arkworks.** Es la ruta del árbol. `Groth16::setup` existe y se usa; lo que
no existe es el **arnés de contribuciones**: el repo llama `setup` una vez, con
una semilla comprometida, y no hay forma de que un segundo contribuyente añada su
entropía ni de combinar dos aportaciones. Un `setup` de un contribuyente con la
semilla publicada es exactamente lo que hoy hay, y no mejora nada por llamarlo
ceremonia.

**Veredicto.** La ceremonia es **factible** con el circuito real y sin tocar una
línea de Solidity; lo que falta es (i) congelar el circuito —que depende de la
decisión de `P-12`—, (ii) cerrar `P-08`, y (iii) escribir el arnés multiparte
sobre arkworks (o portar a circom, que es la opción cara). La estimación honesta
del trabajo pendiente es de **herramienta nueva**, no de criptografía nueva.

### 4.3 Lo que la ceremonia no arregla

Ni `P-08` en su día (lo cierra el instalador, y está cerrado: §2.3), ni
`P-01`/`P-16` (semántica del statement), ni que el circuito sea un prototipo:
`src/zk/README.md` lo dice con todas las letras — «Nothing here is a production
circuit: M4 proves the pipeline and its cost, not a deployment». Una ceremonia
sobre un circuito que no es de producción sella un circuito que no es de
producción.

## 5. Lo que este documento deja abierto

| ID | Qué | Quién |
|---|---|---|
| `P-08` | análisis cerrado y **corrección aplicada en el árbol** el 2026-11-02 (decisión 7 de `team1-reserved-work.md` §6); pendiente sólo el re-anclaje | owner: el re-anclaje, junto al merge de `v0.2.3` |
| `G3` | ceremonia: factible, con herramienta pendiente (§4) | depende de `P-12` y del congelado |
| `B-8` | cerrado por decisión (2026-11-26): `ci-foundry.yml` certifica `SlitherTriage` y `P08DegenerateKey`; el gate no se amplía | — |
| residual §3.1 | asunción de despliegue, no fila nueva; su sitio es la cabecera de `AVIPStakeVault` | junto al re-anclaje |
| arnés de verificación | el `OUT_DIR` es posicional; dos scripts escriben dentro del baseline de todos modos, y el manifiesto trackeado hay que restaurarlo tras un re-run (§2.6) | anotado, no tocado |

## 6. Reproducción de todo lo anterior

```bash
# C1 + C4: triaje y regresión
cd integrations/avalanche
forge test --match-path test/SlitherTriage.t.sol        # 11 passed
forge test --match-path test/P08DegenerateKey.t.sol    # 13 passed
forge test                                             # 340 passed / 0 failed / 1 skipped (15 suites)
forge fmt --check && forge lint                        # limpio; 4 notas previas en DeployScripts.t.sol

# C5: la clave real sigue encajando en el contrato
forge test --match-path test/M4dRealKey.t.sol          # 11 passed

# C6: la evidencia numérica
bash verification/run_all.sh /tmp/verify-run              # 38 scripts, 38 exit 0
git checkout -- verification/output_manifest.txt         # ver §2.6 (2)
```

El primer argumento de `run_all.sh` es el `OUT_DIR`, posicional (`usage: bash
verification/run_all.sh [--resume] [OUT_DIR]`), no una opción con nombre.

Nota sobre `forge test` y la caché: tras añadir un fichero de test, `forge test`
puede responder `No tests found in project!` con `compilation skipped`. Es la
caché, no el test; `forge test --force` lo arregla y **CI no lo sufre** (no tiene
`cache/`). Está anotado en `execution-r6-2026-11-02.md` §5.

## 7. Lo que se pide al owner

1. **`P-08` — decidido el 2026-11-02: aplicado, pendiente sólo el re-anclaje.**
   El owner lo sacó de `T1-M1` (decisión 7 de `team1-reserved-work.md` §6) y el
   diff está en el árbol desde ese día: +14 líneas en `Groth16Verifier.sol`,
   `P08DegenerateKey` de 6+1 skipped a 13 verdes, `SlitherTriage` con su PoC
   invertido, suite `340/0/1`, gas sin cambios. Lo que queda es lo que este
   carril no puede hacer solo: **entrar en el re-anclaje único, no antes del
   merge de `v0.2.3`**. Nada de esto se ha commiteado, empujado ni sellado.
2. **`B-8`: se cierra por CI, no por el gate.** El gate mide 11/11 y no corre
   `SlitherTriage` ni `P08DegenerateKey`; no se amplía para hacerlo. La
   certificación viene de `ci-foundry.yml:62`, que corre `forge test` sobre
   `integrations/avalanche` (más `forge fmt --check` y `forge lint`), así que los
   dos ficheros se ejecutan en CI. G2 y G3 son greps sobre logs; añadir más greps
   no certifica nada. Quien cite el gate como garantía de estos dos está citando
   el archivo equivocado: la garantía es el workflow.
3. **`E-02` (candidato, §5 de `open-items.md`): las cifras del circuito.** Las
   apariciones de `94,438` y `3.9 s` son de **V3**, no del circuito que el
   registry instala (M4d, 4,827 restricciones), y `4,827` no aparece en `README.md`
   ni en `docs/grants/`. El paper sí nombra V3 en cada aparición; el README no
   nombra M4d en ninguna. La decisión es si eso se corrige con una cláusula —este
   documento no toca el paper.

Nada más. Los otros puntos de §5 no piden decisión: están medidos y anotados
donde un auditor los va a buscar.



