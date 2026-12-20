# v0.3.0 — decisiones abiertas y estado de P5

**Fecha:** 2026-12-18 (America/Caracas). **Rama:** `audit/gap01-numbers`.
**HEAD de referencia:** `45e1fde`. **Estado:** inventario para que decida Ilich;
este documento **no decide**. No edita paper, registro, gate, scripts, tests,
contratos, ancla ni sellados.

**Base:** plan ORCH-002 en `diamond-protocol/docs/v0.3.0-audit-orchestration-plan.md`;
progreso en `docs/audit/evidence/2026-12-17-orch002-progress.md`; estado en
`docs/audit/evidence/2026-12-17-diamond-status.md`. Cuando el plan y los ficheros
difieren, manda la medición del árbol y se explicita la diferencia.

## Resumen

| ID | Tema | Estado | Recomendación (no vinculante) | ¿Bloquea v0.3.0? |
|---|---|---|---|---|
| D-01 | R1CS / `feat/r1cs-freeze` | rama sin fusionar; documento `candidate, not frozen`; no re-ejecutada en este pase | **Excluir de v0.3.0** y mantener la rama como candidata; no presentar el statement como congelado | No, si se excluye por escrito. Sí, si se decide incluir |
| D-02 | Fixture `M4D_VALIDATOR` / statement root | el run Fuji usó override; fixture por defecto intacto | **Aceptar y documentar** el override como herramienta de demo; no presentar el fixture por defecto como el del run | No; el paper debe nombrar el run y el override |
| D-03 | ORCH-001 RT-01…RT-07 y token/sink | 7 findings, 6 nuevos aceptados, 1 duplicado; sin fixes de protocolo | **Declarar limitaciones** en v0.3.0; no cambiar protocolo en P5 | No, si se declara; sí para G-Aud-5 si se ignora |
| D-04 | Hueco 1 — números/procedencia | cerrado a nivel de análisis con residuo; no es 0 unresolved | Cerrar con la disposición de provenance (agente A) y el registro regenerado | Sí para G-Aud-2 y para el paper |
| D-05 | Hueco 2 — determinismo G3 (35/38) | **cerrado**: 38/38, `COMPARED 38 DIFFERENCES 0`; G3 ya exige cobertura 38 | No re-ejecutar si no cambian scripts; re-anclar en P5 | El re-anclaje está pendiente (G11); no requiere decisión nueva |
| D-06 | Hueco 3 — `SafeForkTest` | **cerrado**: B-9; 355/0/0 con RPC, 354/0/1 offline | Registrar las dos cifras y el skip; sin decisión | No |
| D-07 | Claves | gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos; no hay backup cifrado auditado | No afirmar exposición; dejar backup/rotación como operación aparte | No es bloqueo de release; sí para G-Aud-7 completo |
| D-08 | Otros pendientes | ver §8 | Cada uno con su evidencia y coste | Algunos sí (paper, provenance, Halmos, gas) |

---

## D-01 — R1CS y `feat/r1cs-freeze`

### Evidencia

- Rama local/remota `feat/r1cs-freeze`, tip `12a2f30` (un commit sobre su base
  `19065ed`); `49` commits por detrás de `main` (`e3f2ea3`) y `62` por detrás de
  `audit/gap01-numbers` en el momento de escribir esto.

  ```text
  git log --oneline main..feat/r1cs-freeze
  12a2f30 feat(zk): add a deterministic R1CS serializer and pin the candidate M4d hash
  git diff --stat main...feat/r1cs-freeze
  7 files changed, 262 insertions(+)
  ```

- El commit añade `src/zk/src/r1cs_hash.rs`, `src/zk/scripts/r1cs_hash.sh`,
  `r1cs_hash_output.txt`, `docs/architecture/statement-freeze.md` y
  `docs/architecture/reputation-api-contract.md`. No cambia el circuito.
- Salida fijada en la rama: `r1cs_sha256=32361ab5854d456efa1a9b8bda7792ccc3a86bc8968185d1a86b8eeee27eccd2`,
  `constraints=4827`, `instance_variables=5`, `witness_variables=3892`,
  `non_zero_coefficients=74930`, `public_inputs=4`,
  `max_norm_contract=18446744073709551616`, `fixture_index=4`, `fixture_epoch=0`,
  `src_zk_circuit_commit=93b18391e984922e1ca72ba605cb1a932614cfd4`.
- `statement-freeze.md` se declara **candidate, not frozen**; dice que el cierre
  depende de `T1-M2` (`P-12`, `P-18`, `P-17`, `B-4`) y que la ceremonia instala
  un verifier para exactamente este R1CS cuando Ilich decida congelar.
- `docs/reviewer-packet.md` §"Known limits" 6 ya dice que `feat/r1cs-freeze`
  debe reproducir el digest de Fuji, ser determinista en `ci-rust` y pasar
  revisión documental antes de presentarse.
- **Defectos de evidencia de la candidata:**
  - `r1cs_hash_output.txt` imprime `src_zk_circuit_commit=93b18391…`, mientras
    `statement-freeze.md` declara como último cambio de circuito `eedf3a11…`.
  - `statement-freeze.md` afirma que `git diff eedf3a1..HEAD -- src/zk` es
    vacío; en la rama no lo es: añade 5 ficheros/117 líneas en `src/zk`
    (serializer, script, salida y Cargo).
  - `.github/workflows/ci-rust.yml` ejecuta `cargo test` por crate, pero no
    ejecuta `r1cs_hash.sh` ni comprueba el digest.
  - En este pase **no** se re-ejecutó el build/hash de Rust; el dato anterior es
    lo que la rama fija, no una reproducción nueva.

### Opciones

| Opción | Qué implica | Coste | Riesgo/bloqueo |
|---|---|---|---|
| **A. Incluir en v0.3.0** | Rebase/merge sobre la base actual; reproducir el hash en clon limpio; añadir comprobación en CI-Rust; corregir las dos inconsistencias documentales; actualizar `statement-freeze` y la API de reputación al registry del run 2026-12-16 (`0x7705…`, no sólo `0x8DE8…`); revisión documental | Medio: Rust + CI + revisión | Aun así el estado será **candidate, not frozen** mientras `T1-M2` no cierre; presentarlo como congelado sería falso |
| **B. Excluir de v0.3.0** | No fusionar; conservar la rama y los documentos con su estado `candidate`; declarar en el paper/release que la congelación del statement está fuera de v0.3.0 | Bajo | Ninguno de contenido; el G-Aud-8 no depende de R1CS. Si Ilich quiere mostrar el artefacto, se cita como candidata, no como prueba |
| **C. Fusionar sólo documentación** | Llevar `statement-freeze.md`/`reputation-api-contract.md` como candidatos, sin el serializer | Medio: rearrastrar referencias de registry/estado | Las dos plantillas citan el deployment original `0x8DE8…` y el estado sin epoch; habría que corregirlas para no contradecir el run 2026-12-16 |

### Recomendación (no vinculante)

**B** para v0.3.0, salvo que Ilich decida celebrar la congelación ahora y acepte
el coste de A. En cualquier caso, el paper no debe decir "R1CS congelado",
"statement frozen" ni "ci-rust verificado" mientras no se haya reproducido el
digest y resuelto la inconsistencia `93b1839`/`eedf3a1`. El estado honesto es
**candidato, no congelado**.

**Decisión que corresponde a Ilich:** incluir (A), excluir (B) o fusionar sólo
documentación (C); y, si es A, ordenar el cierre de `T1-M2` antes de hablar de
congelación.

---

## D-02 — Fixture `M4D_VALIDATOR` y statement root

### Evidencia

- `src/zk/src/m4d_fixture.rs:157-160`: el emisor lee `M4D_VALIDATOR` del entorno;
  si existe, sustituye `validators[fixture::ADMISSION_INDEX]` por esa dirección.
  Si no existe, el fixture por defecto no cambia. El emisor escribe siempre en
  `integrations/avalanche/test/fixtures/M4dGroth16Fixtures.sol`.
- El fixture commiteado está en su forma por defecto:
  `sha256 172da317f2e95e315dc44472a640224da6b1a3d697cecd93e462a2440cf9a9e4`;
  `STATEMENT_ROOT` por defecto `6105938163859590773966593243891138936289191320889329618475491144456189011390`,
  `STATEMENT_VALIDATOR` por defecto `435886155672405361841334550125050854938346586543`,
  `STATEMENT_NORM` `665564939881284858`, epoch `0`.
- El run Fuji 2026-12-16 usó el override para el validador
  `0xD3471723d550c17524eA20b0A227c4Ff81532F83`; el `statementRoot` del run fue
  `19386427458600898125227779017930826182155729717114311358740394397448214663187`,
  el tensor y el circuito de 4,827 restricciones no cambiaron y
  `verifyThreshold` devolvió `true`. Docs:
  `docs/audit/fuji-20261216.md` §"Validator fixture and epoch".
- El recuento oficial `src/zk/scripts/m4d_fixture.sh` reprodujo 4,827 y dejó el
  fixture byte-idéntico (`172da317…`): `docs/audit/evidence/2026-12-17-m4d-constraints.md`.
- Tests: `354 passed / 0 failed / 1 skipped` offline y `355 passed / 0 failed /
  0 skipped` con RPC (`2026-12-17-safefork-gap3.md`). El fixture por defecto es
  el que consumen los tests; el override no está en CI.
- **Riesgo operativo:** ejecutar el override con `bash src/zk/scripts/m4d_fixture.sh`
  reescribe el fixture *commiteado* en el árbol de trabajo. Para reproducir el
  run hay que correrlo en un worktree/copia temporal o restaurar el fixture
  después; no hay opción de salida alternativa en el emisor.

### Opciones

| Opción | Qué implica | Coste | Riesgo/bloqueo |
|---|---|---|---|
| **A. Aceptar y documentar** (recomendada) | El fixture por defecto y los tests son el artefacto auditado; el override es una herramienta de demo explícita. El paper/evidencia dice que el run Fuji usó el override y cita su statement root; no afirma que el fixture commiteado sea el del run | Bajo: nota/evidencia; el paper ya se edita en P5 | Ninguno, si se dice con claridad. Cierra la "auditoría de cierre" del fixture sin tocar código |
| **B. Retirar el override** | Quitar la variable de entorno o el soporte de override tras el run | Bajo/medio: toca `src/zk`, no el ancla | No hace falta para v0.3.0; puede romper la reproducción del run documentado si se hace sin archivar la evidencia |
| **C. Convertir el override en fixture oficial** | Commitear el fixture con el validador del run | Medio: cambia tests/statement root y la evidencia | **No recomendado**: invalidaría el fixture por defecto que sostiene la suite y confundiría el artefacto con un run de testnet |
| **D. Endurecer el emisor** | Añadir `--output`/`--stdout` y exigir restauración explícita del fixture | Medio: código nuevo | Mejora futura; no debe mezclarse con P5 si se puede evitar |

### Recomendación (no vinculante)

**A**, con una frase explícita en el paper o en `v0.3.0-notes.md`: el run Fuji
usó el override `M4D_VALIDATOR`; el fixture commiteado es el default; el tensor
y el circuito son los mismos, el statement root y la prueba son los del run. Si
se quiere cerrar como evidencia formal, dejar una nota reproducible con el
comando y la advertencia de que el emisor reescribe el fixture y hay que
restaurarlo (`git checkout -- integrations/avalanche/test/fixtures/M4dGroth16Fixtures.sol`).

**Decisión que corresponde a Ilich:** aceptar el override como limitación
declarada (A), retirarlo (B) o cambiar a fixture oficial (C).

---

## D-03 — ORCH-001: RT-01…RT-07 y limitaciones token/sink

### Evidencia

`diamond-protocol/orchestration/ORCH-001-result.md` y
`ORCH-001-orchestrated.json`: 7 findings del revisor, 6 nuevos aceptados, 1
duplicado (`RT-04`); baseline 5 findings aceptados, score ponderado 7; el test
de orquestación **no es PASS completo** porque no había telemetría de coste
(`cost` nulo; no se inventa el 2×). No se editó código del proyecto.

| ID | Hallazgo | Severidad | Disposición que corresponde decidir |
|---|---|---|---|
| `RT-01` | El vault mide sólo el delta del receptor; un token con fee-on-transfer pagado por el emisor rompe la solvencia (`AVIPStakeVault.sol:87-93,430-445`) | medium | Limitación de token (declarar) o fix de contrato; no ambos en P5 |
| `RT-02` | `WAD_PER_UNIT=1e18` con el floor hace que un slash mínimo mueva 0 unidades (`AVIPStakeVault.sol:241-248,381-388`) | low | Limitación de escala/deployment (declarar) o ajuste de deployment |
| `RT-03` | `scripts/check.sh` de `diamond-lean` no rechaza `admit` ni enumera `lemma`/ejemplos (`scripts/check.sh:5-18`) | low | Fix en `diamond-lean` (repo separado) o limitación declarada |
| `RT-04` | Wording: el portfolio llama "penalty" al reward penalizado (`CollusionPenalty.lean:16-21`) | low | Duplicado de `BL-001`; no es un hallazgo nuevo |
| `RT-05` | La rama ABI de `burn` sin retorno no tiene test (`IERC20BurnableMinimal.sol:18-20`) | low | Test nuevo o limitación; el fixture `MockERC20` ya tiene un caso no-retorno documentado, pero el control dedicado no está |
| `RT-06` | El constructor acepta un sink EOA; debit/payFee revierten después (`AVIPStakeVault.sol:241-248`) | low | Validación en constructor/script o limitación de deployment |
| `RT-07` | El handler acota withdraw a `withdrawable`, así que la regresión de lock no se alcanza (`AVIPInvariants.t.sol:153-161`) | low | Mejora del handler de invariantes o limitación de cobertura |

Hallazgos previos relevantes para token/sink, ya en `TR-002`/`static-analysis.md`:
`BL-003` `receiveFunds` es permissionless y puede inflar métricas de burn;
`BL-004` el sink confía en el retorno de `burn` sin medir su delta; ambos se
pueden declarar como limitaciones de token/base de auditoría. `M8` ya advierte
que fee-on-transfer, tokens que devuelven `false` y tokens que revierten quedan
fuera del modelo de invariantes (`AVIPInvariants.t.sol:52`). `TR-002` §Limits
dice que el token de Fuji es `MockBurnableERC20` con `mint` público y que el
stake no tiene valor económico.

No se encontró en el árbol un fix de protocolo para RT-01…RT-07 ni un test
`RT-` dedicado; `SlitherTriage.t.sol` cubre hallazgos `R6-37` (reentrancy,
CEI, etc.), no estos RT. El plan ORCH-002 §4 AUD-03 prohíbe introducir fixes de
protocolo en el mismo commit que la edición del paper.

### Opciones

| Opción | Qué implica | Coste | Riesgo/bloqueo |
|---|---|---|---|
| **A. Declarar limitaciones en v0.3.0** (recomendada) | Una subsección/tabla de límites: supuestos de token (sin fee-on-transfer, sin rebase/hooks, `burn` con retorno conforme), permissionless sink, confianza en el retorno de `burn`, escala `WAD_PER_UNIT`, sink EOA, alcance del handler de invariantes, `check.sh` de Lean. Cada RT con su disposición | Bajo/medio: paper y notas; sin tocar contratos | G-Aud-5 se satisface por disposición declarada; no hay que tocar bytecode ni re-ejecutar Foundry/Fuji |
| **B. Corregir en P5** | Cambiar contratos y tests (token delta del emisor, validación de sink, etc.), re-ejecutar Foundry/deep y probablemente re-desplegar o justificar contra Fuji | Alto: bytecode nuevo, gas/deployment, evidencia Fuji se queda vieja | No recomendado en P5; contradice la regla de no mezclar fixes de protocolo con paper; además el verifier es de desarrollo y el token es mock |
| **C. Mixto: tests ahora, fixes después** | Añadir tests de RT-05/RT-06/RT-07 y declarar los demás; el fix de protocolo va post-v0.3.0 | Medio | Aumenta el lote de P5 y puede mover el ancla; útil si Ilich quiere reducir el residuo de tests, pero no es necesario para publicar |

### Recomendación (no vinculante)

**A** para v0.3.0: disponer cada RT como "limitación declarada" o
"fuera de alcance justificado", y no presentar la suite/ORCH-001 como prueba de
esas propiedades. Si Ilich quiere entrar a arreglar, que sea post-release y con
una línea base de auditoría decidida — no en el mismo commit que el paper.

**Decisión que corresponde a Ilich:** A, B o C; y si algún RT se arregla, en qué
lote posterior. El texto de límites no debe prometer más de lo que el test
demuestra.

---

## D-04 — Hueco 1: números y procedencia

**Estado:** **cerrado a nivel de análisis, con residuo declarado**. No es "0
claims sin procedencia" y no debe presentarse como tal mientras no se cierre
G-Aud-2.

Evidencia base (2026-12-17): `docs/audit/evidence/2026-12-17-closure.md`;
`docs/audit/provenance-summary.md`; `tools/provenance_check.py`.

**Medición viva en `45e1fde`** (ejecutada en este pase; manda sobre el resumen
escrito):

```bash
python3 tools/provenance_check.py
# ALL: literal 265, rounded 147, needs_label 303, no_match 70,
#      ambiguous 82, uncheckable 416, historical 2, reference 1
# MAIN_SET 355: literal 146, rounded 60, needs_label 75, no_match 27,
#      ambiguous 20, uncheckable 27
# MAIN_UNVERIFIED 149
# COBERTURA_DE_REGISTRO literal+rounded = 412 / 1286
# pendientes de etiqueta = 303
```

La medición viva da **412/1,286** literal+redondeo, **206/355** del conjunto
principal y **149** pendientes; `docs/audit/provenance-summary.md` y
`2026-12-17-diamond-status.md` todavía imprimen 409/201/154 y 310 `needs_label`
(el commit `45e1fde` añadió mapeos; el resumen no se regeneró). Hay que
regenerar el resumen o citar el comando, no copiar la cifra vieja.

La tabla de disposición de los 355 del conjunto principal está en
`docs/audit/provenance-main-dispositions.csv`; los 8 `no_match` originales se
resolvieron con `tools/provenance-map.csv`; F-013 `8.8537` y F-019 `694` quedan
como evidencia histórica. Las 4 discrepancias que el plan llama "P5" están en
§8.1 de este documento.

**Decisión/trabajo:** el agente de provenance debe llevar las 1,286 filas a
disposición explícita y `unresolved=0` (el plan ORCH-002 lo exige como criterio
de aceptación), y el `claim-registry.csv` sellado debe regenerarse tras la
edición del paper. Hasta entonces, `verified` no se extiende a los `needs_label`
ni a los `uncheckable`.

**Coste/bloqueo:** moderado; bloquea G-Aud-2 y las afirmaciones de "todo
provenance cerrado". No requiere decisión de Ilich sobre el método; sí la
revisión de las disposiciones que el agente proponga.

---

## D-05 — Hueco 2: determinismo G3

**Estado:** **cerrado**. La opción 2 se implementó el 2026-12-17:
`verification/run_all.sh --compare` emite `COMPARED 38 DIFFERENCES 0`,
`verification/audit-gate.sh` exige cobertura 38 y G3 está en PASS. Evidencia:
`docs/audit/evidence/2026-12-17-determinism-gap2.md` y
`verification/fase1_determinism_evidence.txt:62`.

No hay decisión pendiente de contenido. Lo que queda es de custodia: esos dos
scripts cambiaron después del último ancla, por lo que G11 está en FAIL hasta el
re-anclaje único de P5 (ver `2026-12-18-p5-release-plan.md` §0). No hay que
repetir los 38 scripts si no cambia ningún script de verificación; si P5 toca
`run_all.sh`, `audit-gate.sh` o un script de la suite, hay que re-ejecutar la
comparación antes de anclar.

**Límite declarado:** `fase1_determinism_evidence.txt` **no** está dentro de los
11 pares del root (D13). G3 lo lee; G11 no lo sella. Este documento recomienda
mantener el contrato de 11 pares en v0.3.0 y declarar el límite; ampliarlo a 12
es una decisión de diseño aparte que tocaría `fase0_anchor.sh`, `dgate.py` y
selftest.

---

## D-06 — Hueco 3: `SafeForkTest`

**Estado:** **cerrado** el 2026-12-17 (`B-9`): `SafeForkTest` se ejecutó con RPC
y sustituye el skip por un test real. Evidencia:
`docs/audit/evidence/2026-12-17-safefork-gap3.md`; `docs/audit/open-items.md`
§3.5. Conteos: **355 passed / 0 failed / 0 skipped** con RPC; **354 passed / 0
failed / 1 skipped** offline (el skip es `SafeForkTest.setUp()` sin
`FUJI_RPC_URL`).

No hay decisión pendiente. El paper/notas deben citar la condición (con/sin RPC)
y no presentar 355/0/0 como el resultado offline. `FUJI_RPC_URL` no se publica.

---

## D-07 — Claves

**Estado confirmado:** **las claves no están expuestas; no hay constancia de
incidente.** No debe afirmarse lo contrario ni convertirse en un hallazgo de
exposición. Evidencia:
`docs/audit/evidence/2026-12-18-orchestration-plan.md:12-13,54`;
`docs/audit/evidence/2026-12-17-diamond-status.md:52`;
`docs/audit/evidence/2026-12-17-orch002-progress.md:21,36,49`.

**Matiz necesario:** el plan ORCH-002 §AUD-05 escribe "inventariar claves:
deployer (expuesto)" como elemento de inventario. Esa palabra no está respaldada
por la evidencia de estado y no debe repetirse como si fuera un incidente. Lo
que sí está abierto es que **no hay backup cifrado de claves auditado** y que la
rotación/inventario no se ha verificado en un entorno privado. No confundir
"no auditado" con "expuesto".

### Opciones

| Opción | Qué implica | Coste | Bloqueo |
|---|---|---|---|
| **A. Registrar el alcance del escaneo y dejar backup/rotación para operación aparte** (recomendada) | El release cita gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos, con fecha 2026-12-14; no afirma "sin incidente"; declara que el backup cifrado no está auditado | Bajo | No bloquea v0.3.0; mantiene G-Aud-7 en parcial hasta que se haga en privado |
| **B. Verificar backup cifrado + restore antes del release** | Inventario y copia cifrada fuera del repo; prueba de restore en directorio limpio; se registra sólo una atestación no sensible, nunca material de clave | Medio | Puede bloquear el cierre de G-Aud-7; no es requisito del paper |
| **C. Inventario/rotación completa antes de v0.3.0** | Toca operación y posiblemente direcciones/deployment | Alto | Contradice la secuencia de ORCH-002 ("la rotación no se mezcla con la auditoría; va al final") |

**Decisión que corresponde a Ilich:** cuándo se hace el backup/restore privado.
En el release, la frase permitida es "gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos; no se afirma sin incidente; backup
cifrado no auditado". No se debe escribir que hay un incidente ni que las claves
están "verificadas como seguras" sin esa comprobación.

---

## D-08 — Otros pendientes del plan ORCH-002

### 8.1 Las cuatro discrepancias P5

| Fila (classification) | Paper | Evidencia | Qué falta decidir |
|---|---|---|---|
| `43` | `+26.6\%` en `tab:whitewashing` (`main.tex:224`) | `dt_convergence_output.txt:26` da `rel_err +0.2655`; 4 decimales no determinan 26.6 | Imprimir más dígitos o declarar intervalo/precisión; no cambiar la cifra a ojo |
| `711` | `4.8 \times 10^{-16}` en `tab:tensor-error` (`main.tex:377`) | No está en `tucker_analysis_output`; lo más cercano es `<1e-14`/`0.0000%` | Sustituir por el bound impreso, quitar la cifra o aportar la salida que la produce |
| `902` y `1431` | `3.9~s` citado a `src/zk/scripts/m4b_output.txt` | Ese fichero no contiene el tiempo; medido el 2026-12-17: 5 corridas, mediana **3.994 s**, rango 3.775–4.009 s, entorno Intel i5-8500 / 15 GiB / Linux Mint 21.3 / rustc 1.94.1 | Usar mediana/rango con entorno, o declarar la cifra histórica y corregir la cita; no dejar "3.9 s" atribuido a una salida que no lo imprime |

La propuesta de redacción está en `docs/audit/p5-cover-numbers.md`; el pase no
edita el paper. Esa decisión es de Ilich (y del agente `paper-inputs` para el
texto), no de este documento.

### 8.2 Paper v0.3.0 y entradas

- `main.tex` sigue en v0.2.3. Faltan: etiquetas V3/M4d, Fuji 2026-12-16
  (`0x7705…` frente a `0x8DE8…`), 355/0/0 con RPC y 354/0/1 offline, deep
  24/24 como fuzzing con muestra 20/11 (no tasa agregada), Halmos como
  **no concluido** (mientras siga así), Lean como 7 modelos algebraicos de repo
  separado, AI disclosure (hoy sólo en README, aprobada 2026-12-11) y los
  límites de token/sink/ORCH-001.
- Agent `paper-inputs` produce el texto/evidencia el 2026-12-18; este documento
  no duplica ese trabajo. La regla sigue siendo: una cifra, un script; si algo
  es inferencia, se dice.

### 8.3 Halmos

**Estado:** inconcluso. `TR-001` documenta la rama con assertion activa cortada
por timeout externo; no hay `Counterexample` ni prueba de alcanzabilidad. No se
re-ejecutó Halmos en este pase. El plan de orquestación lo mantiene abierto
(agente `halmos`). Decisión editorial si sigue inconcluso: publicar "Halmos no
concluido, con la rama y el timeout documentados" (recomendado) o retirar la
mención; **nunca** "Halmos passed" ni "verificado simbólicamente". Si el agente
obtiene un PASS real, se actualiza el texto y se cita alcance exacto.

### 8.4 Gas de admisión: 395,255 frente a 416,703

El plan ORCH-002 §AUD-03 pide revisar "395,255 del paper vs 416,703 del run
nuevo". **No se encontró `416,703` en el árbol ni en las ramas consultadas**;
sólo aparece en el plan. La evidencia Fuji 2026-12-16 no publica ese gas, y el
paper v0.2.3 imprime 395,255 de una medición separada. Antes de usarlo hay que
localizar el log/comando que lo produce o retirarlo; no puede entrar en el paper
como cifra sin script. Si aparece y es un gas de receipt (`gasUsed`) distinto de
la ventana `gasleft()`, declarar la convención; si no, no comparar. No bloquea
si no se cita.

### 8.5 Fuji: relectura y artefactos crudos

- Direcciones, transacciones y estado están en `docs/audit/fuji-20261216.md`;
  el run es testnet, key de desarrollo, token mock, un validador. La auditoría
  AUD-04 pide re-lectura independiente/hash por hash si se exige para el cierre
  final; sigue siendo un pendiente de verificación, no un fallo detectado.
- Los JSON de broadcast de la ejecución **no están versionados** (gitignored) y
  no se encontró una ruta de backup privado registrada en la evidencia. El plan
  pide archivarlos en backup privado y dejar en el repo sólo hashes/acta.
  Decisión operativa: confirmar el backup privado y registrar su ubicación no
  sensible, o declarar el límite. No bloquea el paper si las tx hashes y las
  lecturas están publicadas, pero sí la reproducibilidad offline de los recibos.

### 8.6 AI disclosure

`README.md` §"AI-use disclosure" está aprobado (2026-12-11); el paper no lo
lleva. ORCH-002 AUD-06 pide añadirlo. Decisión de Ilich: incluir una declaración
breve en el paper v0.3.0 (recomendado, coherente con README) o declarar que la
divulgación vive sólo en el repositorio. Si se añade al paper, queda sellada por
el ancla.

### 8.7 Backup/restore y auditoría externa

- Bundle/restore verificados (`ots-backup-2026-12-09`); backup cifrado de claves
  no auditado (D-07).
- No hay auditoría externa, mainnet, ceremonia ni integración ACP-99; no se
  simula. El techo es "testnet research integration". Debe constar en el paper,
  en las notas y en la descripción del depósito.

### 8.8 Provenance y registro

El registro sellado `docs/audit/claim-registry.csv` no se editó en este pase.
La regeneración con tokenizador ampliado, transformaciones/etiquetas y punteros
es clase B (mueve el ancla) y va en el lote único de P5, junto con la edición
del paper. El agente `provenance` debe cerrar `unresolved=0`; las cifras vivas y
la diferencia con el resumen están en D-04. No se debe declarar "G-Aud-2
cumplido" hasta que la medición lo muestre.

### 8.9 Resumen de bloqueos que dependen de Ilich

| Pendiente | ¿Quién decide? | ¿Bloquea v0.3.0? |
|---|---|---|
| D-01 R1CS incluir/excluir | Ilich | Sólo si se decide incluir; excluir por escrito no bloquea |
| D-02 fixture override | Ilich / paper-inputs | No, si se declara |
| D-03 ORCH-001: limitar o arreglar | Ilich | No, si se declara; G-Aud-5 lo exige |
| D-04 provenance y 4 discrepancias | Ilich revisa disposición; agente A | Sí (G-Aud-2 y paper) |
| D-05 determinismo | Sin decisión nueva | Sólo el re-anclaje (G11) |
| D-06 SafeFork | Cerrado | No |
| D-07 claves/backup | Ilich (operación) | No para release; sí para G-Aud-7 completo |
| Halmos | Ilich / agente B | No, si se publica como inconcluso; sí para afirmarlo |
| Gas 416,703 | Sin evidencia | No, si no se cita; sí si se quiere usar |
| Fuji relectura/JSON | Ilich / AUD-04 | No para el paper; sí para cierre de AUD-04 |
| AI disclosure | Ilich | No, si se decide y se declara |
| DOI `25340637` | Ilich (sesión Zenodo) | Sí para cerrar release; no para paper/ancla |

## Lo que no se verificó en este pase

- No se ejecutó Rust ni el hash R1CS de `feat/r1cs-freeze`.
- No se ejecutó Halmos ni la suite Foundry; los conteos citados son de la
  evidencia commiteada.
- No se ejecutó una nueva corrida de los 38 scripts; la evidencia de G3 es la
  commiteada.
- No se accedió a Zenodo con autenticación ni se verificó el DOI reservado.
- No se editó ni selló nada; el detalle de comandos y riesgos está en
  [`2026-12-18-p5-release-plan.md`](2026-12-18-p5-release-plan.md).
