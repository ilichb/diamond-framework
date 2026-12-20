# Cierre de procedencia — hueco 1 (2026-12-18)

**Rama:** `audit/gap01-numbers`, base `45e1fde`.
**Scope:** `tools/provenance*`, `docs/audit/provenance-closure.csv`, este informe.
**Sin anclaje, sin OTS, sin push.** No se editó `docs/paper/main.tex`,
`docs/audit/claim-registry.csv` (sellado), `docs/audit/numerical-verification.md`
(sellado), `audit-gate` ni el ancla.

## Resultado

`docs/audit/provenance-closure.csv` tiene **1,286 filas** (una por fila del
registro), ids únicos = registro, **0 unresolved/pending**, y cada fila tiene una
disposición final en el conjunto permitido.

| Disposición | Filas |
|---|---:|
| `verified_literal` | 324 |
| `verified_rounded` | 164 |
| `derived` | 359 |
| `measured` | 28 |
| `definition_parameter` | 288 |
| `reference` | 68 |
| `estimate` | 38 |
| `historical` | 13 |
| `errata_p5` | 4 |
| **Total** | **1,286** |

Verificados mecánicos (`verified_literal` + `verified_rounded`) = **488**.
El checker mecánico reporta **497** `literal+rounded`; la diferencia son 9 filas
que se degradan a `estimate`/`definition_parameter` porque el valor es una
estimación con `~`/`Estimated` o un fragmento de tokenización (ver «Degradaciones»
abajo). No se cuentan como verificados.

El cierre **no** usa `unresolved` como disposición: la validación falla si una
fila queda sin disposición o fuera del conjunto permitido.

## Baseline y salida final del checker

Baseline `45e1fde` (corrida inicial, mapa sin los 3 mapeos nuevos):
`literal+rounded = 412/1,286`; conjunto principal: 149 pendientes
(75 `needs_label`, 27 `no_match`, 20 `ambiguous`, 27 `uncheckable`).

Salida final de `python3 tools/provenance_check.py`:

```text
script 554 {'ambiguous': 33, 'literal': 214, 'rounded': 109, 'needs_label': 113, 'no_match': 42, 'uncheckable': 43}
F-log 371 {'no_match': 19, 'rounded': 61, 'needs_label': 126, 'literal': 113, 'ambiguous': 37, 'uncheckable': 15}
text 358 {'uncheckable': 358}
mapped 3 {'historical': 2, 'reference': 1}
ALL {'uncheckable': 416, 'ambiguous': 70, 'literal': 327, 'rounded': 170, 'needs_label': 239, 'no_match': 61, 'historical': 2, 'reference': 1}
WEAK_<=2_STATUS {'uncheckable': 243, 'ambiguous': 38, 'literal': 153, 'rounded': 43, 'needs_label': 239, 'no_match': 40, 'reference': 1}
MAIN_SET 355 {'uncheckable': 27, 'rounded': 67, 'needs_label': 78, 'literal': 146, 'ambiguous': 10, 'no_match': 27}
MAIN_UNVERIFIED 142 {'uncheckable': 27, 'needs_label': 78, 'ambiguous': 10, 'no_match': 27}
COBERTURA_DE_REGISTRO literal+rounded = 497 / 1286 ; pendientes de etiqueta = 239
```

`MAIN_UNVERIFIED 142` es un estado **mecánico** del checker, no una fila sin
disposición: las 142 filas están clasificadas en la tabla de cierre. El checker
sigue teniendo 239 `needs_label` globales; todas tienen disposición final.

### Correcciones al checker (solo lo necesario)

1. **Cadena F-log.** Las filas `F-log F-NNN` indexan
   `docs/audit/numerical-verification.md`, no `main.tex`. El checker leía la
   línea del paper; se corrigió en `provenance_check.py` para usar el fichero
   F-log cuando `section` empieza por `F-log `. Esto afecta al anclaje de
   etiquetas y a la detección de referencias. Efecto: F-log literal 52→113,
   rounded 48→61, needs_label 192→126, no_match 26→19, ambiguous 38→37.
2. **Ratios `x`.** El regex de números cortaba `16.1290x` a `16`, produciendo
   `ambiguous`/`no_match` falsos. Se añadió el sufijo opcional `x`/`×` y se
   limpia antes de `parse_num`/`sig_figs`. Efecto: `literal`/`rounded` suben en
   el checker (por ejemplo 741, 746, 751, 756, 761 y 1091 pasan a `rounded`).
3. **Mantisas en notación científica.** `tools/provenance-map.csv` añade
   transformaciones para `23` (`×1e-10`), `31` (`×1e-7`) y `34` (`×1e8`), con
   las mantisas `1.415225e10`, `3.1893e07`, `3.135455e-08`. Las filas `562`,
   `712`, `867`…`882`, `897`, `898` (token `10`/`6`) son la base/exponente de la
   notación, no una claim: se disponen `reference`.

No se tocó el mapa de las cuatro discrepancias para «arreglarlas»: `43`, `711`,
`902` y `1431` siguen sin verificación mecánica y llevan `errata_p5`.

## Conjunto principal

Baseline: 355 filas, 149 pendientes (75/27/20/27). Final del checker: 142
pendientes (78/27/10/27); se resolvieron 7 `ambiguous` a `rounded` (`23` por el
mapa; `741`, `746`, `751`, `756`, `761`, `1091` por el regex de ratios), 3
`ambiguous` pasaron a `needs_label` (`707`, `753`, `770`, tuplas de rango), y el
resto se revisó fila a fila.

Disposiciones del conjunto principal (355 filas):

| Disposición | Filas |
|---|---:|
| `verified_literal` | 146 |
| `verified_rounded` | 64 |
| `definition_parameter` | 53 |
| `derived` | 38 |
| `measured` | 8 |
| `estimate` | 26 |
| `reference` | 16 |
| `errata_p5` | 4 |
| **Total** | **355** |

Las 142 filas pendientes del checker están todas en overrides explícitos de
`tools/provenance-dispositions.csv` (no se usó una regla ciega para `EMPIR`).
Las 3 filas que el checker daba por `rounded` en el conjunto principal y que se
degradaron a `estimate` son `803` (~6.5M), `1304` (~10 min) y `1306` (~2 min);
por eso las filas no verificadas del principal son 145 (142 + 3).

Clasificación del principal por estado:

- **75 `needs_label` originales (+3 nuevas):** parámetros/definiciones (dt, m, k,
  semilla, F0, B, S_slash, umbrales, tuplas de rango), derivaciones (errores
  relativos, n*, 22.4 = 1−0.7764), estimaciones de runtime y referencias de
  notación. Los tokens ≤2 cifras sin etiqueta anclada **no** se cuentan como
  verificados.
- **27 `no_match`:** constantes EIP-1108 (45,000; 34,000k; 142; 150; 34,000;
  68,000; 136,000), σ=0,05, semilla 42, exponentes de notación, estimaciones
  (~206k, ~470M, ~30M, ~6.5M, ~250k) y runtimes (~34 s).
- **10 `ambiguous`:** `43`, `711`, `902`, `1431` (errata); `739`, `748` (tuplas
  `(1,1)`, `(3,3)`); `1155` (parámetro F0=1.2 F0*); `1295` (22.4 derivado);
  `1302`, `1308` (runtime ~24 min, ~130 s).
- **27 `uncheckable`:** en-text (`522`, `523`, `182`, `1481`–`1486`), tablas
  resumen sin ruta de salida (`904`–`906`, `1424`–`1429`, `1488`), referencias
  de sección `10.2` (`510`, `511`, `1475`–`1478`) y tuplas de rango (`1479`,
  `1480`). Cada una tiene disposición y evidencia en el CSV.

Detalle por disposición (todas las filas, no solo el principal):

| Clase | `verified_literal` | `verified_rounded` | `derived` | `measured` | `definition_parameter` | `reference` | `estimate` | `historical` | `errata_p5` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `ANALIT` | 2 | 0 | 241 | 5 | 2 | 26 | 0 | 0 | 0 |
| `DESIGN` | 0 | 0 | 0 | 2 | 86 | 0 | 0 | 0 | 0 |
| `EMPIR` | 206 | 95 | 71 | 15 | 91 | 10 | 37 | 0 | 3 |
| `REF` | 112 | 60 | 47 | 6 | 109 | 32 | 1 | 13 | 0 |
| `UNIT` | 4 | 9 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| **Total** | **324** | **164** | **359** | **28** | **288** | **68** | **38** | **13** | **4** |

## Qué se verificó mecánicamente y qué no

**Mecánico (`verified_literal`/`verified_rounded`):** el token coincide con un
número de una salida comprometida, literalmente o dentro del intervalo de
redondeo de sus cifras significativas. Para tokens de ≤2 cifras significativas
el checker exige además que la etiqueta de la claim esté anclada en la línea de
salida (o en el `label_anchor` declarado). El checker no prueba que una raíz
comprometa el tensor real; eso sigue siendo el fraud proof de la capa de datos
(A7).

**No mecánico (clasificación, no verificación):**

- `derived` (359): valores calculados o reexpresados en el paper/F-log que no
  tienen coincidencia literal (porcentajes, cocientes, `n*`, `22.4 =
  1−0.7764`, `0.037 = 1/27.2`, sumas de gas, conteo de 22 entradas del F-log,
  etc.). No se presentan como verificados.
- `measured` (28): mediciones de gas, tiempo, block time, cuantiles y TPR que no
  obtuvieron coincidencia literal/anclada en la evidencia del registro, o que
  son ocurrencias duplicadas de una errata. Ejemplos: 181,142 gas, 306,253 y
  286,144 gas, 9.0542, 0.972, 11.0 s, 28.0 s, 142 gas de overhead.
- `definition_parameter` (288): entradas, parámetros, definiciones, semillas,
  `n`/`m`/`k`, umbrales, constantes EIP-1108, tuplas de rango, conteos de
  circuitos. No son claims empíricas.
- `estimate` (38): valores con `~`, `approximately` o `Estimated` (runtimes,
  ~206k/~470M/~30M/~6.5M/~250k).
- `reference` (68): referencias de sección/tabla/escenario, metadatos
  bibliográficos y bases/exponentes de notación científica; no son claims
  numéricas independientes.
- `historical` (13): valores refutados o superados registrados en el F-log
  (4.7, 8.8537, 694, 0.75, 0.628, 37, 22.4406, 887.4748, 113,142, 384).
- `errata_p5` (4): las cuatro discrepancias de abajo.

**Degradaciones (9):** `525`, `526`, `527`, `1304`, `1306`, `1321` (runtimes con
`~`), `803` (~6.5M, `Estimated`) y `1790`/`1791` (fragmentos `10`/`000` de
`10 000`). El checker las daba por literal/rounded; el cierre no las cuenta como
verificadas.

## Las cuatro errata y lo que P5 debe aplicar

| ID | Línea | Token | Corrección concreta | Evidencia |
|---|---:|---|---|---|
| `43` | 224 | `26.6` | `26.55` (0.2655 × 100) | `dt_convergence_output.txt:26` (`rel_err +0.2655`, 4 decimales) |
| `711` | 377 | `4.8` | `< 10^{-14}` (y `0.0000%` en la tabla) | `verification/baseline_verified/tucker_analysis_output.txt` (clean `0.0000%`; conclusión `<1e-14`) |
| `902` | 612 | `3.9` | mediana `3.994 s`, rango `3.775–4.009 s` (5 corridas) | `docs/audit/evidence/2026-12-17-m4b-prove.md` |
| `1431` | 1351 | `3.9` | mediana `3.994 s`, rango `3.775–4.009 s` (5 corridas) | `docs/audit/evidence/2026-12-17-m4b-prove.md` |

`902` y `1431` citan `src/zk/scripts/m4b_output.txt`, que no contiene tiempo de
prueba; P5 debe corregir también la cita (o usar la evidencia de 5 corridas con
entorno: Intel Core i5-8500, 15 GiB RAM, Linux Mint 21.3, rustc/cargo 1.94.1,
HEAD `58348c5`).

**Ocurrencias duplicadas del mismo valor (no son `errata_p5`, pero P5 debe
corregirlas igual):**

- `3.9 s` aparece en las líneas 43, 537, 551, 555, 591, 612, 1351 y 1505 del
  paper. `902` y `1431` son las filas `errata_p5`; las filas `523` (L43), `813`
  (L537), `826` (L551), `839` (L555), `890` (L591) y `1482` (L1505) están
  `measured` con la nota de que el valor queda superado por 3.994 s. P5 debe
  aplicar la misma corrección en las 8 ubicaciones.
- `4.8e-16` aparece en el paper en L377 (fila `711`, `errata_p5`) y L389 (fila
  `725`, `measured` con nota). P5 debe corregir ambas a `< 1e-14`.
- `26.6` aparece solo en L224 (fila `43`).

**Otros cambios de P5 (fuera de las cuatro filas de errata, pero necesarios):**

- Circuito: `94,438` restricciones y `3.9 s` son **V3/M4b**; el circuito
  instalado es **M4d con 4,827** restricciones. Etiquetar por circuito
  (`docs/audit/p5-cover-numbers.md`).
- Gas: `286,144` es la llave V3 de tres inputs (no instalable hoy); `306,253` es
  la llave M4d instalada de cuatro inputs. No intercambiar.
- El F-log `F-012` (L176) también dice `4.8e-16`; el F-log está sellado y no se
  tocó. Si P5 reconcilia el F-log, debe revisar esa línea.
- Si P5 cambia los tokens `26.6`, `4.8` y `3.9` en el paper, el
  `claim-registry.csv` sellado quedará desalineado en esas filas; la
  regeneración del registro corresponde a la integración de P5. No se editó el
  registro.

## Reproducción

```bash
python3 tools/provenance_check.py
python3 tools/provenance_check.py --closure-out docs/audit/provenance-closure.csv
python3 tools/provenance_closure.py
```

Salida de `tools/provenance_closure.py`:

```text
PROVENANCE_CLOSURE
rows 1286
registry_rows 1286
unresolved 0
dispositions {'definition_parameter': 288, 'derived': 359, 'errata_p5': 4, 'estimate': 38, 'historical': 13, 'measured': 28, 'reference': 68, 'verified_literal': 324, 'verified_rounded': 164}
checker_status {'ambiguous': 70, 'historical': 2, 'literal': 327, 'needs_label': 239, 'no_match': 61, 'reference': 1, 'rounded': 170, 'uncheckable': 416}
wrote docs/audit/provenance-closure.csv
VALIDATION 1286 rows; 0 unresolved; all dispositions in allowed set
```

Validación independiente:

```text
rows 1286
unique_ids 1286
match_registry_ids True
unresolved 0
sum_dispositions 1286
errata_ids ['43', '711', '902', '1431']
empty_evidence_for_disposition 0
```

Dos corridas consecutivas del checker y del cierre producen la misma salida
(comparación `diff` vacía).

## Archivos y límites

- Nuevos/actualizados: `tools/provenance_check.py`, `tools/provenance-map.csv`,
  `tools/provenance_closure.py`, `tools/provenance-dispositions.csv`,
  `docs/audit/provenance-closure.csv`,
  `docs/audit/evidence/2026-12-18-provenance-closure.md`.
- No se tocaron: `docs/paper/main.tex`, `docs/audit/claim-registry.csv`,
  `docs/audit/numerical-verification.md`, `audit-gate`, ancla, OTS.
- Los 449 overrides explícitos cubren las 142 filas pendientes del principal,
  las 95 `EMPIR` no-principales y las 200 `REF` no-principales (las 6 `REF` del
  principal ya están en las 142), más 12 filas revisadas fuera de esos conjuntos
  (9 degradaciones y 3 duplicados de errata). El resto de filas `ANALIT`/
  `DESIGN` en-text se clasifica con la regla documentada (bibliografía/
  notación/referencia → `reference`; `ANALIT` → `derived`; `DESIGN` →
  `definition_parameter`).
- El cierre no prueba la raíz del tensor (A7) ni sustituye una auditoría
  externa. `verified_*` significa coincidencia mecánica con una salida
  comprometida y etiqueta anclada, no «auditado».
