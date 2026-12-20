# G3 — cierre de determinismo 38/38: mecanismo y evidencia

**Fecha:** 2026-12-19. **Base del clon:** `audit/gap01-numbers` `32df2ab`.
**Ámbito:** este documento. No se editaron `verification/run_all.sh`,
`verification/audit-gate.sh`, `verification/fase1_determinism_evidence.txt`,
ningún fichero sellado ni el ancla. No hay push. El repositorio real fue de solo
lectura en este sandbox; el documento se preparó en un clon de trabajo y se
entrega como commit/patch para integrar.

**Ficheros leídos (fuente primaria):**

- `verification/run_all.sh` (202 líneas).
- `verification/audit-gate.sh` (258 líneas).
- `verification/fase1_determinism_evidence.txt` (62 líneas).

**Fuentes de apoyo para cobertura y procedencia:**
`verification/README.md`, `verification/count_manifest.txt`,
`verification/baseline_verified/manifest.txt`, `verification/output_manifest.txt`,
`verification/output_manifest.sha256`, `verification/anchor_root.sha256`,
`docs/audit/evidence/2026-12-17-determinism-gap2.md`,
`docs/audit/evidence/2026-12-17-determinism-p5-plan.md`,
`docs/audit/evidence/2026-12-18-open-decisions.md` (D-05).

---

## 0. Resultado en una frase

**G3 dejó de ser un chequeo que pasaba con `DRIFT=0` y cobertura 35/38.** Desde
el commit `39e502f` (2026-12-17) exige, además de `DRIFT=0` y de que el log exista
y no esté vacío, una línea exacta **`COMPARED 38 DIFFERENCES 0`** en
`verification/fase1_determinism_evidence.txt`. Esa línea la produce
`run_all.sh --compare` tras comparar byte a byte las 38 salidas de la corrida
contra `verification/baseline_verified/`; el EVID conserva las tres líneas
históricas `COMPARED 35` y añade una sola línea de cobertura 38. G2, por su lado,
exige 38 líneas `EXIT 0` (históricas), 38 comandos en el README y 38 en
`count_manifest.txt`.

En el clon a `32df2ab`: **G2 PASS y G3 PASS**. G10 y G11 fallan porque el ancla
todavía no se ha re-derivado tras el cambio de harness/gate (re-anclaje único de
P5); eso es custodia pendiente, no un fallo de G3. El EVID **no** está entre los
11 ficheros del root; G3 lo lee y G11 no lo sella (límite declarado en D-05).

---

## 1. Los tres ficheros y sus papeles

| Fichero | Papel | Líneas clave |
|---|---|---|
| `verification/run_all.sh` | Orquestador: ejecuta los 38 comandos del bloque `## Running` del README, captura stdout+stderr, escribe manifiesto y lista cerrada de salidas; con `--compare` compara cada salida con una referencia y emite `COMPARED … DIFFERENCES …`; con `--evidence-file` anexa el resultado al log. | Opciones 48-65; extracción de comandos 72-79; bucle 110-164; comparación 143-161; línea final 186-195 |
| `verification/audit-gate.sh` | Gate G1–G11. G2 verifica exits y conteo; **G3** verifica cobertura 38 y `DRIFT=0`; G10 verifica hashes de outputs y ancestro del HEAD; G11 re-deriva el ancla. | G2 54-77; **G3 79-100**; G10 178-220; G11 222-250; salida 252-258 |
| `verification/fase1_determinism_evidence.txt` | Log máquina de Fase 1: cabecera de la corrida durable, 38 líneas `EXIT 0` (históricas, no reescritas por la corrida de comparación), tres comparaciones históricas `COMPARED 35`, y la línea de cobertura 38 añadida el 2026-12-17. | Cabecera 1-7; `EXIT 0` 10-44, 52, 57, 60; `COMPARED 35` 47-49; cierre 61-62 |

---

## 2. La guarda G3 exacta

### 2.1 Código vigente

`verification/audit-gate.sh:79-100`:

```text
# ---- G3: Reproducibilidad (cobertura 38 y 0 DRIFT) --------------------------
# Definicion: grep -c "DRIFT" "${EVID}" == 0, y una linea
# "COMPARED 38 DIFFERENCES 0" que acredite que la comparación cubre las 38
# salidas. Un "COMPARED 35" historico no satisface la cobertura.
# [ADAPTED] precondicion de existencia: un conteo de cero es satisfacible sin
# log.  Antes de contar se exige que ${EVID} exista y no este vacio (-s); si no,
# G3 es FAIL.  Sin esta precondicion la guarda pasaba en vacio con un EVID
# inexistente (prueba negativa B-2 de docs/audit/post-closure-audit.md §3: el
# mismo ensayo daba G3 PASS con el log ausente).  Hoy ese caso queda enmascarado
# por G2 (que tambien cae a 0/${want}), pero G2 podria relajarse a un ratio y
# entonces G3 seria un PASS falso.
G3="$(count 'DRIFT' "${EVID}")"
G3C="$(count 'COMPARED 38 DIFFERENCES 0' "${EVID}")"
if [ ! -s "${EVID}" ]; then
    emit G3 FAIL "log de evidencia ausente o vacio: ${EVID}"
elif [ "${G3C:-0}" -lt 1 ]; then
    emit G3 FAIL "sin COMPARED 38 DIFFERENCES 0 (cobertura 35/38 o incompleta)"
elif [ "${G3:-0}" -eq 0 ]; then
    emit G3 PASS "COMPARED 38 DIFFERENCES 0; lineas DRIFT = 0"
else
    emit G3 FAIL "lineas DRIFT = ${G3}"
fi
```

`count()` es `grep -c "$1" "$2" 2>/dev/null || true` (línea 43). `EVID` por
defecto es `verification/fase1_determinism_evidence.txt` (línea 26).

### 2.2 Tabla de decisión

| Estado del EVID | G3C (líneas `COMPARED 38 DIFFERENCES 0`) | G3 (líneas `DRIFT`) | Resultado |
|---|---:|---:|---|
| Ausente o vacío | — | — | **FAIL** `log de evidencia ausente o vacio` |
| Existe, sin `COMPARED 38 DIFFERENCES 0` | 0 | 0 | **FAIL** `sin COMPARED 38 DIFFERENCES 0 (cobertura 35/38 o incompleta)` |
| Existe, con `COMPARED 38 DIFFERENCES 0` y sin `DRIFT` | ≥1 | 0 | **PASS** `COMPARED 38 DIFFERENCES 0; lineas DRIFT = 0` |
| Existe, con `COMPARED 38 DIFFERENCES 0` y con `DRIFT` | ≥1 | >0 | **FAIL** `lineas DRIFT = N` |

La comprobación es **de contenido del log**, no de re-ejecución: el gate no
vuelve a correr `run_all.sh` ni recalcula `cmp`. La comparación byte a byte la
hace `run_all.sh` en el momento de la corrida; G3 verifica que el log contiene la
línea exacta y que no contiene líneas `DRIFT`.

### 2.3 Antes del cierre: por qué 35/38 pasaba

En `39e502f^`, G3 era:

```text
G3="$(count 'DRIFT' "${EVID}")"
if [ ! -s "${EVID}" ]; then
    emit G3 FAIL "log de evidencia ausente o vacio: ${EVID}"
elif [ "${G3:-0}" -eq 0 ]; then
    emit G3 PASS "lineas DRIFT = 0"
else
    emit G3 FAIL "lineas DRIFT = ${G3}"
fi
```

El log histórico tenía tres `COMPARED 35 DIFFERENCES 0` y cero `DRIFT`; por tanto
G3 pasaba con 35/38 cubiertos. La prueba negativa B-2
(`docs/audit/post-closure-audit.md:207`) mostró además que, con el log ausente,
`grep -c DRIFT` devolvía 0 y G3 pasaba en vacío; la precondición `-s` se añadió
para cerrar eso. La opción 2 del P5 cerró la segunda parte: **exigir la línea de
cobertura 38**, no solo la ausencia de drift. El gate actual conserva la
precondición y añade `G3C`.

**Consecuencia práctica:** un log con tres `COMPARED 35 DIFFERENCES 0`, cero
`DRIFT` y ningún `COMPARED 38` **ya no pasa G3**. El mensaje lo distingue:
`cobertura 35/38 o incompleta`.

### 2.4 G2 no es G3 (por qué se necesitan las dos)

G3 compara bytes; **no** comprueba códigos de salida. G2
(`audit-gate.sh:54-77`) sí lo hace:

- `want="$(cman scripts)"` → 38 desde `count_manifest.txt:16`.
- `readme_n` = número de líneas `python3` del bloque `## Running` del README → 38.
- `missing` = líneas `MISSING` en `baseline_verified/manifest.txt` → 0.
- `G2` = líneas `EXIT 0` en el EVID → 38 (históricas; ver §6).
- PASS si README == `want`, `missing == 0` y `G2 == want`.

Por tanto, el cierre 38/38 es la conjunción:

- **G2**: 38 scripts catalogados, 38 líneas `EXIT 0` históricas en el EVID, 0
  `MISSING`, y el README coincide con el manifiesto sellado.
- **G3**: 38 comparaciones byte a byte registradas, 0 diferencias, 0 `DRIFT`.

G3 por sí sola **no** prueba que los scripts terminaran con exit 0; un script que
fallara pero cuya salida coincidiera con la referencia incrementaría `COMPARED`
igual. G2 cuenta 38 `EXIT 0` en el EVID, pero esas líneas son **históricas**: el
`run_all.sh` de la corrida `--compare` no escribe líneas `EXIT` en el EVID;
escribe el código de salida en `${OUT_DIR}/manifest.txt`, que en la corrida de
2026-12-17 era temporal y no se commiteó. El detalle está en §6, punto 5. Por eso la
lectura correcta de "38/38" incluye G2 **y** G3, y aun así hay que declarar que
los rc de la corrida de comparación no quedaron en el repo.

### 2.5 Trazabilidad y límite del log

- G3 lee `verification/fase1_determinism_evidence.txt`; **ese fichero no está
  entre los 11 ficheros de `verification/anchor_root.sha256`**. El root sella
  `run_all.sh`, `audit-gate.sh`, `fase0_anchor.sh`, `output_manifest.txt`,
  `output_manifest.sha256`, el workflow, `claim-registry.csv`, el F-log, el
  content-audit, `count_manifest.txt` y `main.tex`; **no** el EVID. D-05 lo
  declara: "`fase1_determinism_evidence.txt` **no** está dentro de los 11 pares
  del root (D13). G3 lo lee; G11 no lo sella." (`2026-12-18-open-decisions.md`,
  D-05).
- G3 tampoco verifica los hashes de las 38 salidas. Eso lo hacen G10
  (`sha256sum -c` de `output_manifest.sha256` y del manifiesto maestro) y G11
  (re-derivación del ancla). En el clon a `32df2ab`, `sha256sum -c --quiet
  verification/output_manifest.sha256` **pasa**; G10 falla por el manifiesto
  maestro (ancla antigua) y G11 por la re-derivación, no por los 38 outputs.
- El EVID es un fichero versionado y committed (git lo rastrea), pero su
  integridad frente a ediciones depende de la historia git y de la revisión, no
  del sello del ancla. G3 es una guarda de contenido dentro de un gate cuyo
  contrato de sellado es de 11 pares; el límite está declarado y no se amplía en
  este documento.

---

## 3. Cómo se produce `COMPARED 38 DIFFERENCES 0`

### 3.1 Extracción de los 38 comandos

`run_all.sh:72-79`:

```bash
mapfile -t CMDS < <(
    grep -oE '^[[:space:]]*python3 [^[:space:]]+' "${README}" | awk '{print $2}'
)
```

`README` es `verification/README.md`. El bloque `## Running` está en las líneas
36-76 del README y tiene **38** líneas `python3 …` (comprobado:
`grep -cE '^[[:space:]]*python3[[:space:]]' verification/README.md` → 38). El
orden del array es el del README. Si no se encuentra ningún comando, el script
sale con error (líneas 76-79).

### 3.2 Bucle, captura y comparación

El bucle principal (`run_all.sh:110-164`) hace, para cada `rel` del array:

```bash
script_path="${SCRIPT_DIR}/${rel}"
name="$(basename "${rel}")"
stem="${name%.py}"
out_file="${OUT_DIR}/${stem}_output.txt"
...
python3 "${script_path}" > "${out_file}" 2>&1
rc=$?
...
OUTPUTS+=("${out_file}")

if [ -n "${COMPARE_DIR}" ]; then
    ref="${COMPARE_DIR}/${stem}_output.txt"
    if [ -s "${out_file}" ] && [ -s "${ref}" ] && cmp -s "${out_file}" "${ref}"; then
        COMPARED=$((COMPARED + 1))
    else
        DIFFERENCES=$((DIFFERENCES + 1))
        if [ -s "${out_file}" ] && [ -s "${ref}" ]; then
            echo "run_all.sh: DRIFT ${name}"
            if [ -n "${EVIDENCE_FILE}" ]; then
                echo "DRIFT ${name}" >> "${EVIDENCE_FILE}"
            fi
        else
            echo "run_all.sh: DRIFT ${name} (salida ausente)"
            if [ -n "${EVIDENCE_FILE}" ]; then
                echo "DRIFT ${name} (salida ausente)" >> "${EVIDENCE_FILE}"
            fi
        fi
    fi
fi
...
printf '%-38s %6s %10s %13s\n' "${name}" "${rc}" "${runtime}" "${bytes}" >> "${MANIFEST}"
```

Puntos exactos:

- La salida capturada es **stdout + stderr juntos** (`> "${out_file}" 2>&1`), y
  es ese fichero el que se compara. No se comparan por separado stdout/stderr ni
  los CSV/JSON intermedios.
- La referencia es `${COMPARE_DIR}/${stem}_output.txt`; con
  `--compare verification/baseline_verified` es
  `verification/baseline_verified/<stem>_output.txt`.
- `COMPARED` incrementa **solo** si ambos ficheros existen y son no vacíos
  (`-s`) y `cmp -s` devuelve 0 (idénticos byte a byte).
- Si falta la salida o la referencia, o si `cmp` difiere, incrementa
  `DIFFERENCES` y escribe `DRIFT <name>` o `DRIFT <name> (salida ausente)` en
  stdout y, si hay `--evidence-file`, en el EVID.
- `COMPARED` y `DIFFERENCES` se inicializan a 0 en las líneas 86-87.
- El script **no** se detiene si un script falla: el código de salida se
  registra en la fila del manifiesto y el bucle sigue (`set -u`, no `set -e`).

### 3.3 La línea final y el bloque de evidencia

`run_all.sh:186-195`:

```bash
if [ -n "${COMPARE_DIR}" ]; then
    compare_line="COMPARED ${COMPARED} DIFFERENCES ${DIFFERENCES}"
    echo "run_all.sh: ${compare_line}"
    if [ -n "${EVIDENCE_FILE}" ]; then
        {
            echo "# --- comparación byte a byte $(date -u +%Y-%m-%dT%H:%M:%SZ) contra ${COMPARE_DIR} ---"
            echo "${compare_line}"
        } >> "${EVIDENCE_FILE}"
    fi
fi
```

Por tanto:

- La línea **no se teclea**: `${COMPARED}` y `${DIFFERENCES}` son contadores
  incrementados en el bucle. El `38` sale de haber hecho 38 comparaciones que
  pasaron `cmp -s`; el `0` sale de no haber incrementado `DIFFERENCES`.
- La línea se escribe **solo** si se pasó `--compare`; el bloque de anexo al EVID
  se escribe **solo** si además se pasó `--evidence-file`. Sin `--compare` no hay
  línea; sin `--evidence-file` no se toca el EVID (se imprime en stdout).
- El comentario que precede a la línea lo escribe el harness con la fecha UTC y
  el valor literal de `${COMPARE_DIR}`. El EVID tiene:

```text
# --- comparación byte a byte 2026-12-17T18:03:43Z contra verification/baseline_verified ---
COMPARED 38 DIFFERENCES 0
```

Eso fija dos datos de procedencia: la corrida se hizo el **2026-12-17 a las
18:03:43 UTC** y la referencia fue **`verification/baseline_verified`**. El
`OUT_DIR` de la corrida no queda en esa línea.

### 3.4 Por qué `DRIFT=0`

`DRIFT` solo se escribe en las ramas de fallo del bloque `if [ -n
"${COMPARE_DIR}" ]` (líneas 148-158), con dos formas: `DRIFT ${name}` o
`DRIFT ${name} (salida ausente)`. El EVID tiene cero líneas que contengan
`DRIFT` (`grep -c 'DRIFT'` → 0). Eso significa que, en las 38 iteraciones
comparadas, no hubo ningún fallo de `cmp -s` ni ninguna salida/referencia
ausente o vacía. La ausencia de `DRIFT` es consistente con
`DIFFERENCES 0`: ambos contadores se alimentan de la misma rama.

**No confundir:** `DRIFT=0` por sí solo no dice nada de la cobertura si el log
no tiene la línea de 38; es el agujero que cerró `39e502f` (tres `COMPARED 35`,
cero `DRIFT`). G3 exige ya las dos cosas.

### 3.5 Qué comando produjo el 38/38

**Registrado en el repo:**

- El plan de aceptación (`docs/audit/evidence/2026-12-17-determinism-p5-plan.md:59`)
  documenta:

```bash
bash verification/run_all.sh --compare verification/baseline_verified /tmp/p5-det-run
```

  con la expectativa "38 EXIT 0; COMPARED 38 DIFFERENCES 0; 0 líneas DRIFT".
  Ese comando **no** incluye `--evidence-file`, así que por sí solo no escribiría
  la línea en el EVID; solo la imprimiría en stdout y en el manifiesto temporal.
- El bloque que añadió la línea al EVID (`run_all.sh:189-194`) exige
  `--evidence-file`. La línea tiene el formato exacto que emite ese bloque; si
  la generó el harness (la hipótesis documentada en el plan y en el commit), la
  invocación incluyó algo equivalente a:

```bash
bash verification/run_all.sh \
  --compare verification/baseline_verified \
  --evidence-file verification/fase1_determinism_evidence.txt \
  /tmp/<out-dir>
```

- **El argv exacto y el `OUT_DIR` no están registrados en el repo.** El EVID solo
  guarda la línea con el timestamp y `${COMPARE_DIR}`. No hay un transcript del
  comando en `docs/audit/evidence/2026-12-17-determinism-gap2.md` ni en el commit
  `39e502f`. Cualquier afirmación de un `OUT_DIR` concreto (por ejemplo
  `/tmp/p5-det-run`) es la del plan, no una grabación de la corrida.
- El `--write-repo-manifest` evita que una corrida con `OUT_DIR` externo
  sobrescriba `verification/output_manifest.txt` (líneas 50, 57, 61-65, 182-184).
  El plan usa `OUT_DIR` externo (`/tmp/p5-det-run`). El commit `39e502f` no
  modifica `verification/baseline_verified/` (`git show --stat`), pero el EVID
  no registra el `OUT_DIR`; la evidencia committed no permite distinguir por sí
  sola entre un `OUT_DIR` externo y una escritura idéntica en el directorio por
  defecto. El plan documenta el externo.
- Para una re-ejecución segura hoy: usar un `OUT_DIR` **distinto** de la
  referencia. El script no rechaza `OUT_DIR == COMPARE_DIR`; si se usara el
  directorio por defecto (`baseline_verified`) con `--compare
  verification/baseline_verified`, se sobrescribiría la referencia y la
  comparación sería consigo misma. El plan evita este caso usando
  `/tmp/p5-det-run`.

---

## 4. Cobertura 38

### 4.1 Contadores observados (clon a `32df2ab`)

| Comprobación | Comando | Resultado |
|---|---|---:|
| Comandos `python3` en `## Running` | `grep -cE '^[[:space:]]*python3[[:space:]]' verification/README.md` | 38 |
| Conteo sellado de scripts | `awk '$1=="scripts"{print $2}' verification/count_manifest.txt` | 38 |
| `EXIT 0` históricas en el EVID | `grep -c 'EXIT 0' verification/fase1_determinism_evidence.txt` | 38 |
| Filas del manifiesto de corrida | `wc -l verification/baseline_verified/manifest.txt` | 39 (cabecera + 38) |
| Exits del manifiesto | `awk 'NR>1{print $2}' verification/baseline_verified/manifest.txt \| sort \| uniq -c` | 38 veces `0` |
| Salidas listadas | `wc -l verification/output_manifest.txt` | 38 |
| Hashes de salidas | `wc -l verification/output_manifest.sha256` | 38 |
| Verificación de hashes | `sha256sum -c --quiet verification/output_manifest.sha256` | OK |
| Línea de cobertura | `grep -c 'COMPARED 38 DIFFERENCES 0' verification/fase1_determinism_evidence.txt` | 1 |
| Líneas de drift | `grep -c 'DRIFT' verification/fase1_determinism_evidence.txt` | 0 |
| Líneas históricas 35 | `grep -c 'COMPARED 35 DIFFERENCES 0' verification/fase1_determinism_evidence.txt` | 3 |
| Ficheros `.py` que ve G1 | `find verification -maxdepth 2 -name '*.py' \| wc -l` | 40 |

### 4.2 Composición de las 38 salidas

| Directorio | Nº | Scripts |
|---|---:|---|
| `stochastics` | 7 | `sim_positivity`, `stationary_stats`, `mfpt_bound_explicit`, `dt_convergence`, `censoring_test`, `mfpt_jump_diffusion`, `cr_ide_solver` |
| `mechanism` | 5 | `frobenius_counterexample`, `fee_specification`, `fee_specification_net`, `financial_floor_sensitivity`, `m05_attack_model` |
| `zk` | 4 | `constraint_count_check`, `soundness_zk_check`, `threshold_quantization`, `succinctness_comparison` |
| `rmt` | 13 | `sim_laplacian`, `calibration_modularity`, `calibration_heavy_tail`, `clique_spectra`, `clique_spectra_seeds`, `asym_weights`, `wilson_intervals`, `recalibrate_top`, `max_statistic`, `q99_standard_error`, `bipartite_power`, `heavy_tail_n5000`, `heavy_tail_scaled_clique` |
| `tensor` | 1 | `tucker_analysis` |
| `data-layer` | 2 | `simulate_data_layer_v3`, `attacker_profit_analytical` |
| `bootstrap` | 4 | `compare_reputation_models`, `sweep_net_gain`, `simulate_bootstrap_net_gain`, `r_std_specification` |
| `fuji` | 2 | `read_fuji_gas`, `measure_block_time` |
| **Total** | **38** | |

La lista exacta, en orden, está en `verification/README.md:39-76` y en los
`EXIT 0` del EVID (`verification/fase1_determinism_evidence.txt:10-44,52,57,60`).
El apéndice A la reproduce.

### 4.3 Por qué G1 dice 40 y G2/G3 dicen 38

`find verification -maxdepth 2 -name '*.py'` da **40**: los 38 catalogados más
`eip_cost_check.py` (script de G7) y `deposit_check.py` (diagnóstico Zenodo que
no escribe salida; `verification/README.md:22-33`). G1 solo exige `≥ 35` y
reporta 40; **no** define la cobertura de la suite. La cobertura de G2/G3 es la
de los 38 comandos del bloque `## Running`, contrastada con
`count_manifest.txt` (`scripts 38`) y con el EVID. Confundir "40 .py" con
"40 salidas" sería un error de lectura del gate.

---

## 5. Origen y commit de la corrida

### 5.1 Corrida durable de la cabecera (2026-10-08)

`verification/fase1_determinism_evidence.txt:1-7`:

```text
# machine log — Fase 1 determinism (Bloque A/B)
# harness: bash verification/run_all.sh   -> OUT_DIR=verification/baseline_verified
# frozen:  verification/baseline_2026-10-06   (congelado local, no versionado: .gitignore,
#          decision D5 — en un clon limpio estas comparaciones no se re-ejecutan; el
#          artefacto anclado y versionado es verification/baseline_verified/)
# corrida durable: 2026-10-08 10:28:23
# suma de runtime_s del manifiesto: 2074.6 s
```

- La comparación histórica era contra `verification/baseline_2026-10-06/`, un
  directorio **no versionado** (D5; `.gitignore`). En un clon limpio no se puede
  re-ejecutar; queda el `baseline_verified/` versionado y anclado.
- La corrida durable produjo la referencia `verification/baseline_verified/` y
  las tres líneas históricas `COMPARED 35 DIFFERENCES 0` (líneas 47-49):
  `frozen_vs_durable`, `run1_vs_durable`, `run2_vs_durable`.
- La suma de `runtime_s` de 2074.6 s es de esa corrida durable; **no** es el
  tiempo de la corrida de 2026-12-17 (que no se registró en el EVID).

### 5.2 Incorporaciones posteriores (P9.5, P10, P10b)

El EVID conserva la historia:

- **P9.5 (2026-10-17):** se incorpora `m05_attack_model.py`; el pipeline pasa a
  36 scripts. El EVID añade `m05_attack_model.py EXIT 0` (línea 52) y una nota
  que dice que las tres comparaciones anteriores siguen cubriendo 35; el script
  no tiene contraparte en `baseline_2026-10-06` (líneas 50-54).
- **P10 (2026-10-18):** `read_fuji_gas.py`; 37 scripts; línea 57.
- **P10b (2026-10-18):** `measure_block_time.py`; 38 scripts; línea 60.

Por eso el log histórico tenía 38 `EXIT 0` pero solo 35 comparaciones: las dos
cosas no son lo mismo. El cierre de 2026-12-17 añade la comparación que cubre
las 38.

### 5.3 La corrida 38/38 y el commit `39e502f`

- **Timestamp del EVID:** `2026-12-17T18:03:43Z` (línea 61).
- **Commit que registra el resultado:**
  `39e502f968f35166dca90053aa42d37f08f1629e`, "audit(gap02): enforce 38/38
  determinism coverage and record full run", fecha
  `2026-12-17T14:07:06-04:00` (= 18:07:06 UTC), padre `53dfbb1`.
- **Qué introdujo `39e502f`** (`git show --stat`): 8 ficheros, 153 altas y 25
  bajas. En los tres relevantes:
  - `verification/run_all.sh` (+55/-6): opciones `--compare`,
    `--evidence-file`, `--write-repo-manifest`; contadores; comparación por
    script; emisión de la línea; no sobrescribir el manifiesto del repo con
    `OUT_DIR` externo.
  - `verification/audit-gate.sh` (+8/-5): G3 exige
    `COMPARED 38 DIFFERENCES 0` además de `DRIFT=0`.
  - `verification/fase1_determinism_evidence.txt`: añade las líneas 61-62
    (comentario con timestamp + `COMPARED 38 DIFFERENCES 0`); conserva todo lo
    histórico.
- **Base documentada de la comprobación:** `297f55e`, clon temporal
  `/tmp/gap01-clean` (`docs/audit/evidence/2026-12-17-determinism-gap2.md:7`).
  Ese documento detalla la comprobación de las 3 salidas que faltaban
  (`m05_attack_model`, `read_fuji_gas`, `measure_block_time`) con `cmp` y
  SHA-256. Su cuerpo dice que en ese pase no se corrió la suite completa de 38;
  la corrida completa que produce la línea del EVID está registrada en el propio
  EVID y en el commit `39e502f` (y en
  `docs/audit/evidence/2026-12-17-determinism-p5-plan.md`, que describe la
  implementación y la aceptación). La autoridad final es el EVID + `39e502f`.
- `39e502f` es ancestro del clon base `32df2ab` (comprobado con `git merge-base
  --is-ancestor`). El único cambio posterior en los tres ficheros es
  `2f5d0ed`, que toca un comentario de G5 en `audit-gate.sh` y no cambia la
  lógica de G3 (diff de 2 líneas). La línea de G3 y el EVID siguen siendo los de
  `39e502f`.

### 5.4 El comando: lo que está y lo que falta

Lo que está documentado:

- `2026-12-17-determinism-p5-plan.md:59`:
  `bash verification/run_all.sh --compare verification/baseline_verified /tmp/p5-det-run`.
- El harness (`run_all.sh:48-60, 143-161, 186-195`) documenta las opciones y el
  formato de la línea.
- El EVID documenta el timestamp y la referencia (`verification/baseline_verified`).

Lo que **no** está registrado:

- El `OUT_DIR` exacto de la corrida 2026-12-17.
- El argv completo (aunque la línea del EVID exige que se pasara
  `--evidence-file`; sin ese flag el anexo no ocurre).
- El host, la versión de Python y de NumPy/SciPy de esa corrida. El
  `requirements.lock` y la reproducción del 2026-11-02 con `cmp` de las 38
  salidas están documentados en `verification/README.md:164-165` y
  `docs/audit/execution-r6-2026-11-02.md`; son evidencia separada, no un
  registro de entorno de la corrida 38/38.
- El manifiesto temporal de la corrida (se escribió en el `OUT_DIR` externo y no
  se commitió; el `baseline_verified/manifest.txt` committed es la referencia).

### 5.5 Ancla y estado de custodia

El cierre de G3 está **en la rama, en el commit `39e502f`**, pero
el ancla todavía no se ha re-derivado tras el cambio de `run_all.sh` y
`audit-gate.sh`:

- `verification/anchor_root.sha256` (11 líneas, root de 11 ficheros) contiene
  hashes de `run_all.sh` (`0e6b5117…`) y `audit-gate.sh` (`612a4c5f…`) que
  **no** coinciden con los ficheros actuales (`b390e728…` y `14306fb5…` en el
  clon a `32df2ab`).
- `verification/audit_manifest.sha256` ancla el commit `7b2bbc6` y fecha
  `2026-12-16T23:46:21Z`; el HEAD del clon es `32df2ab`.
- En el clon, `bash verification/audit-gate.sh` da: G2 PASS, **G3 PASS**, G10
  FAIL ("manifiesto no verifica (38 outputs): manifiesto maestro") y G11 FAIL
  ("ancla no re-derivable (exit 1): … pares sha256 DISCREPAN"); resumen
  `PASS=9 FAIL=2 SKIP=0`.
- Esto es la custodia pendiente del P5, declarada en
  `2026-12-17-determinism-p5-plan.md:1-5` y en `2026-12-18-open-decisions.md`
  D-05: "esos dos scripts cambiaron después del último ancla, por lo que G11
  está en FAIL hasta el re-anclaje único de P5". No es un fallo de G3.
- El EVID no está entre los 11 pares del root; G3 lo lee y G11 no lo sella
  (D-05). El root sella el código que hace la comparación y la guarda, no el
  log que contiene la línea.

---

## 6. Qué NO prueba

1. **No es una re-ejecución.** G3 solo lee el EVID. No vuelve a correr los 38
   scripts ni recalcula `cmp`. La última comparación registrada es
   `2026-12-17T18:03:43Z`; el gate de hoy no demuestra que una corrida nueva dé
   el mismo resultado. Para eso hay que re-ejecutar
   `run_all.sh --compare` (unos ~35 min) en un `OUT_DIR` externo.
2. **No es una prueba de correctitud científica.** Prueba igualdad byte a byte
   contra `verification/baseline_verified/`, no que los scripts sean correctos,
   que el baseline sea correcto, que las fórmulas sean las adecuadas o que las
   afirmaciones del paper se sigan.
3. **No es determinismo entre entornos.** El EVID no registra host, SO, Python,
   NumPy/SciPy ni contenedor de la corrida de 2026-12-17. La reproducción del
   2026-11-02 con `requirements.lock` (38 salidas, `cmp`, 0 diferencias) es
   evidencia separada; no está ligada a la línea de cobertura por un hash de
   entorno.
4. **No prueba cobertura de los 40 `.py`.** La cobertura es de las 38 salidas
   catalogadas. `eip_cost_check.py` y `deposit_check.py` quedan fuera de la
   suite numerada (G7 y diagnóstico, respectivamente); G1 ve 40 `.py` pero G2/G3
   trabajan con los 38 del README/count_manifest.
5. **No prueba los códigos de salida de la corrida de comparación.** G3 compara
   bytes; G2 cuenta 38 `EXIT 0` en el EVID, pero esas líneas son históricas: el
   `run_all.sh --compare` no las reescribe; escribe el `rc` en
   `${OUT_DIR}/manifest.txt`, que en la corrida de 2026-12-17 era temporal y no
   se commiteó. El manifiesto committed `baseline_verified/manifest.txt` es el
   de la corrida durable, con las incorporaciones P9.5/P10/P10b. G2 pasa con el
   log histórico y ese manifiesto; **no hay evidencia committed de los rc de los
   38 scripts en la corrida de comparación de 2026-12-17**. Si un script fallara
   pero su salida coincidiera con la referencia, `COMPARED` incrementaría igual
   y la línea `COMPARED 38` no lo detectaría.
6. **No verifica los hashes de las 38 salidas.** Eso es G10/G11. G3 solo mira la
   línea de cobertura y la ausencia de `DRIFT`. En el clon a `32df2ab`,
   `sha256sum -c` de `output_manifest.sha256` pasa, pero G10/G11 fallan por el
   ancla pendiente; **G3 PASS no equivale a gate completo PASS**.
7. **No sella el EVID.** El log no está entre los 11 ficheros del root; su
   integridad depende de git y de la revisión. La línea `COMPARED 38` no está
   anclada; el código que la exige sí está en el root (cuando se re-ancla). D-05
   declara el límite.
8. **No ata la línea a los scripts actuales ni al README actual.** G2 comprueba
   en tiempo de gate que el README y `count_manifest.txt` coincidan en 38 y que
   haya 38 líneas `EXIT 0` (históricas); no hay un hash de los 38 scripts ni del README dentro del
   EVID. La línea es histórica. Si se cambiara un script manteniendo el conteo
   38, G2 seguiría pasando (mismos conteos) y G3 seguiría viendo la línea
   histórica; la byte-comparación no se repetiría hasta una nueva corrida. La
   protección real es la revisión del cambio y la re-ejecución antes de un nuevo
   ancla.
9. **No re-ejecuta la comparación contra el baseline congelado de 2026-10-06.**
   Ese directorio no está versionado (D5) y no existe en un clon limpio; las
   líneas históricas `COMPARED 35` no son reproducibles desde un clon. La
   corrida de 2026-12-17 compara contra `baseline_verified/`, que sí está
   versionado y anclado. La cadena frozen→durable es histórica; el 2026-11-02
   con `requirements.lock` es una comprobación separada.
10. **No registra el comando exacto ni el entorno.** El EVID solo guarda el
    timestamp y el directorio de comparación; el `OUT_DIR` y el argv completo de
    la corrida 2026-12-17 no están en el repo. Un `OUT_DIR` concreto como
    `/tmp/p5-det-run` es el del plan, no una grabación.
11. **El script no impide un `OUT_DIR == COMPARE_DIR`.** Si se ejecuta con el
    `OUT_DIR` por defecto (`verification/baseline_verified`) y `--compare
    verification/baseline_verified`, se sobrescribe la referencia y se compara
    consigo misma. El plan evita el caso con un `OUT_DIR` externo; el script no
    lo rechaza. Es una advertencia de re-ejecución, no una prueba de que la
    corrida de 2026-12-17 lo hiciera mal.
12. **No lo es todo el "38/38".** La afirmación completa exige G2 (38 exits 0,
    README/count_manifest 38, 0 MISSING) **y** G3 (38 comparaciones, 0 drift);
    además, la custodia del ancla (G10/G11) y el re-anclaje del P5 están fuera
    de G3 y pendientes en este base.

---

## 7. Comprobaciones ejecutadas en el clon (`32df2ab`)

Todas las comprobaciones se hicieron en
`/home/ilich/Documentos/deepseek-harness/default-workspace/g3-explanation-gap01`
(no en el repo real de solo lectura), sin modificar ficheros sellados.

### 7.1 Estáticas

```bash
cd /home/ilich/Documentos/deepseek-harness/default-workspace/g3-explanation-gap01
grep -c 'DRIFT' verification/fase1_determinism_evidence.txt                 # 0
grep -c 'COMPARED 38 DIFFERENCES 0' verification/fase1_determinism_evidence.txt   # 1
grep -c 'EXIT 0' verification/fase1_determinism_evidence.txt               # 38
grep -cE '^[[:space:]]*python3[[:space:]]' verification/README.md          # 38
awk '$1=="scripts"{print $2}' verification/count_manifest.txt              # 38
wc -l verification/baseline_verified/manifest.txt                          # 39
awk 'NR>1{print $2}' verification/baseline_verified/manifest.txt | sort | uniq -c   # 38 0
wc -l verification/output_manifest.txt                                     # 38
wc -l verification/output_manifest.sha256                                  # 38
sha256sum -c --quiet verification/output_manifest.sha256                   # OK
```

### 7.2 Gate completo en el clon

```bash
bash verification/audit-gate.sh
```

Líneas relevantes:

```text
G2   PASS  EXIT 0 = 38/38 scripts (manifiesto)
G3   PASS  COMPARED 38 DIFFERENCES 0; lineas DRIFT = 0
G10  FAIL  manifiesto no verifica (38 outputs): manifiesto maestro
G11  FAIL  ancla no re-derivable (exit 1): fase0_anchor: audit_manifest.sha256   pares sha256 DISCREPAN
PASS=9 FAIL=2 SKIP=0
```

G3 PASS; G10/G11 por ancla pendiente (no por G3).

### 7.3 Controles negativos de G3 (EVID temporal, sin tocar el log del repo)

```bash
# a) EVID sin la línea de cobertura 38
grep -v '^COMPARED 38 DIFFERENCES 0$' verification/fase1_determinism_evidence.txt > /tmp/no38.txt
EVID=/tmp/no38.txt bash verification/audit-gate.sh | grep -E '^G2|^G3|PASS='
# G2 PASS  EXIT 0 = 38/38 scripts (manifiesto)
# G3 FAIL  sin COMPARED 38 DIFFERENCES 0 (cobertura 35/38 o incompleta)
# PASS=8 FAIL=3 SKIP=0

# b) EVID con una línea DRIFT añadida
{ cat verification/fase1_determinism_evidence.txt; echo 'DRIFT demo_output.txt'; } > /tmp/drift.txt
EVID=/tmp/drift.txt bash verification/audit-gate.sh | grep -E '^G2|^G3|PASS='
# G2 PASS  EXIT 0 = 38/38 scripts (manifiesto)
# G3 FAIL  lineas DRIFT = 1
# PASS=8 FAIL=3 SKIP=0

# c) EVID ausente
EVID=/tmp/does-not-exist.txt bash verification/audit-gate.sh | grep -E '^G2|^G3|PASS='
# G2 FAIL  EXIT 0 = 0/38 (manifiesto; esperado: todos)
# G3 FAIL  log de evidencia ausente o vacio: /tmp/does-not-exist.txt
# PASS=7 FAIL=4 SKIP=0
```

Los tres confirman el comportamiento fail-closed de G3: sin cobertura 38 falla,
con drift falla, sin log falla. El segundo y el tercero reproducen, en el gate
actual, las dos condiciones que antes podían pasar (35/38 y log ausente).

### 7.4 La corrida completa no se re-ejecutó

No se corrió `run_all.sh --compare` en esta sesión: son ~35 minutos y la tarea
es explicar/verificar el cierre, no repetirlo. La re-ejecución segura sería:

```bash
# OUT_DIR externo, distinto de la referencia; no toca el EVID del repo
bash verification/run_all.sh --compare verification/baseline_verified /tmp/g3-run
# esperado: COMPARED 38 DIFFERENCES 0; 0 DRIFT; 38 EXIT 0

# si se quiere registrar en un log temporal:
bash verification/run_all.sh --compare verification/baseline_verified \
  --evidence-file /tmp/g3-evidence.txt /tmp/g3-run

# para reproducir el efecto del cierre en el EVID del repo (no hecho aquí):
# añadir --evidence-file verification/fase1_determinism_evidence.txt
# y re-anclar en el lote único de P5.
```

---

## 8. Hallazgos de consistencia (no editados)

1. **`README.md` raíz desactualizado.** `README.md:162-168` todavía dice:
   "`G3` does not flag this: it counts `DRIFT` and requires the log to be
   non-empty", refiriéndose a la cobertura 35/38. Eso describía el gate anterior
   a `39e502f`; el gate actual exige `COMPARED 38 DIFFERENCES 0`
   (`audit-gate.sh:79-100`) y `verification/README.md:154-166` ya dice que el
   límite de 35/38 se cerró en el árbol de trabajo. El README raíz debe
   actualizarse en la edición de release; no es un fichero sellado y este
   documento no lo toca.
2. **`2026-12-17-determinism-gap2.md` mezcla dos pases.** Su cabecera dice que
   la opción 2 se ejecutó (38/38), pero el cuerpo, al narrar la comprobación de
   las 3 salidas, dice que "no se ejecutó la suite completa de 38 en este pase".
   Son dos pases distintos: la comprobación de las 3 salidas en
   `/tmp/gap01-clean` (base `297f55e`) y la corrida completa posterior que
   registró el EVID/commit `39e502f`. Para la cobertura final, la autoridad es el
   EVID (`:61-62`) y `39e502f`; no la frase "no se ejecutó" del pase de las 3.
3. **Ancla pendiente, no defecto de G3.** El clon a `32df2ab` da G3 PASS y
   G10/G11 FAIL; `anchor_root.sha256` tiene los hashes viejos de `run_all.sh` y
   `audit-gate.sh`. D-05 y el plan P5 lo declaran: el ancla se rehace en el
   lote único; no hay que confundir "G3 PASS" con "ancla vigente".
4. **EVID fuera del root (D13).** El contrato de 11 pares no incluye el log;
   G3 lo lee, G11 no lo sella. Se declara como límite. Ampliarlo a 12 pares es
   una decisión de diseño aparte (tocaría `fase0_anchor.sh`, `dgate.py` y
   selftest), no una consecuencia de este cierre.
5. **El comando/OUT_DIR de 2026-12-17 no está grabado.** El EVID da el timestamp
   y la referencia; el plan da un comando de aceptación sin `--evidence-file` y
   un `OUT_DIR` (`/tmp/p5-det-run`) que es del plan, no del registro. No hay que
   presentar `/tmp/p5-det-run` como si estuviera grabado en el commit.

---

## 9. Resumen de comandos

```bash
# 1) Inspección de la guarda y del log
sed -n '79,100p' verification/audit-gate.sh
sed -n '47,62p' verification/fase1_determinism_evidence.txt

# 2) Inspección del emisor de la línea
sed -n '143,161p;186,195p' verification/run_all.sh

# 3) Contadores de cobertura
grep -c 'DRIFT' verification/fase1_determinism_evidence.txt
grep -c 'COMPARED 38 DIFFERENCES 0' verification/fase1_determinism_evidence.txt
grep -c 'EXIT 0' verification/fase1_determinism_evidence.txt
grep -cE '^[[:space:]]*python3[[:space:]]' verification/README.md
awk '$1=="scripts"{print $2}' verification/count_manifest.txt
wc -l verification/baseline_verified/manifest.txt verification/output_manifest.txt verification/output_manifest.sha256
sha256sum -c --quiet verification/output_manifest.sha256

# 4) Gate (en un clon; el repo real es de solo lectura aquí)
bash verification/audit-gate.sh

# 5) Procedencia
git show --stat 39e502f
git show 39e502f -- verification/fase1_determinism_evidence.txt
git merge-base --is-ancestor 39e502f HEAD && echo "39e502f es ancestro"
```

---

## Apéndice A. Las 38 salidas (orden del README)

```text
stochastics/sim_positivity.py
stochastics/stationary_stats.py
stochastics/mfpt_bound_explicit.py
stochastics/dt_convergence.py
stochastics/censoring_test.py
stochastics/mfpt_jump_diffusion.py
stochastics/cr_ide_solver.py
mechanism/frobenius_counterexample.py
mechanism/fee_specification.py
mechanism/fee_specification_net.py
mechanism/financial_floor_sensitivity.py
mechanism/m05_attack_model.py
zk/constraint_count_check.py
zk/soundness_zk_check.py
zk/threshold_quantization.py
zk/succinctness_comparison.py
rmt/sim_laplacian.py
rmt/calibration_modularity.py
rmt/calibration_heavy_tail.py
rmt/clique_spectra.py
rmt/clique_spectra_seeds.py
rmt/asym_weights.py
rmt/wilson_intervals.py
rmt/recalibrate_top.py
rmt/max_statistic.py
rmt/q99_standard_error.py
rmt/bipartite_power.py
rmt/heavy_tail_n5000.py
rmt/heavy_tail_scaled_clique.py
tensor/tucker_analysis.py
data-layer/simulate_data_layer_v3.py
data-layer/attacker_profit_analytical.py
bootstrap/compare_reputation_models.py
bootstrap/sweep_net_gain.py
bootstrap/simulate_bootstrap_net_gain.py
bootstrap/r_std_specification.py
fuji/read_fuji_gas.py
fuji/measure_block_time.py
```

El EVID los registra como `EXIT 0` en las líneas 10-44 (los 35 originales), 52
(`m05_attack_model`), 57 (`read_fuji_gas`) y 60 (`measure_block_time`). Los 38
`output_manifest.txt` y los 38 hashes de `output_manifest.sha256` corresponden a
las salidas `<stem>_output.txt` de esos scripts en
`verification/baseline_verified/`.

---

## Nota final

El cierre G3 es **verificable** en el sentido preciso del gate:
el log committed contiene una línea generada por `run_all.sh --compare` que
acredita 38 comparaciones byte a byte con 0 diferencias; `audit-gate.sh` exige
esa línea y no acepta el histórico `COMPARED 35`; G2 acompaña con 38 `EXIT 0`
históricas y los conteos del README/count_manifest. No es una re-ejecución ni una prueba de
correctitud; el EVID no está sellado en el root de 11 pares y el ancla está
pendiente de re-derivar. Esos límites están declarados y no cambian el hecho de
que la cobertura 35/38 dejó de satisfacer G3.

## Update — 2026-12-19

`README.md` was updated to remove the stale paragraph that said G3 did not enforce
38/38 coverage. It now states that the 2026-12-17 evidence line covers 38 outputs,
that the three historical `COMPARED 35` lines are preserved, and that G3 requires
the exact `COMPARED 38 DIFFERENCES 0` line with zero `DRIFT`.
