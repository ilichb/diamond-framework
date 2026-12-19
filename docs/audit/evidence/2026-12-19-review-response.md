# Revisión v0.3.0 — respuestas de cierre (2026-12-19)

**Estado:** sin ancla, sin push y sin depósito. **HEAD:** ver `git log`; este
documento se integra al final del lote de revisión. DOI v0.3.0 reservado:
`10.5281/zenodo.25340637` (depósito manual pendiente).

## 1. Diff del paper y notas

- Diff completo contra el tag v0.2.3:
  [`2026-12-19-main-tex-v023-v030.diff`](2026-12-19-main-tex-v023-v030.diff)
  (generado con `git diff v0.2.3..HEAD -- docs/paper/main.tex`; 110 inserciones,
  38 eliminaciones en el HEAD actual).
- Notas: [`docs/paper/releases/v0.3.0-notes.md`](../../paper/releases/v0.3.0-notes.md).
  Erratas: [`v0.3.0-errata.md`](../../paper/releases/v0.3.0-errata.md).
  Checklist de depósito: [`v0.3.0-zenodo-deposit.md`](../../paper/releases/v0.3.0-zenodo-deposit.md).

## 2. Las cuatro erratas de procedencia

**Todas existían ya en v0.2.3 (depositado como 10.5281/zenodo.23931553).** No son
errores introducidos por la edición v0.3.0. El detalle está en
`v0.3.0-errata.md`.

| Entry | Row | v0.2.3 location | Original | Correct | v0.2.3? |
|---|---:|---|---|---|---|
| E-02 | 43 | line 224 | `26.6%` | `26.55%` (`0.2655×100`; source exact 26.5490%) | sí |
| E-03 | 711 | lines 377, 389 | `4.8 × 10^{-16}` | `< 10^{-14}` (output prints `0.0000%`/bound) | sí |
| E-04 | 902 | line 612 | `3.9 s` (V3 table) | median `3.994 s`, range `3.775–4.009 s`, 5 runs | sí |
| E-05 | 1431 | line 1351 | `3.9 s` (summary table) | same | sí |

`3.9 s` appeared in eight v0.2.3 passages (43, 537, 551, 555, 591, 612, 1351,
1505); all eight are corrected. Rows 902/1431 were the two table occurrences. The
time is not in `src/zk/scripts/m4b_output.txt`; the corrected source is the
measurement file.

## 3. Claves — alcance de la afirmación

- **Lo que el repo contiene:** `.github/workflows/ci-verify.yml` ejecuta gitleaks
  como **informativo** (`continue-on-error: true`) y con `--no-git` sobre el árbol
  actual; no fija la versión 8.30.1 ni ejecuta historial completo. No encontré un
  log versionado de la corrida 8.30.1 en el repositorio.
- **Lo que reporta el autor:** gitleaks 8.30.1 sobre el historial completo, sin
  hallazgos de claves privadas ni tokens de GitHub. **La fecha de esa corrida no
  está registrada en el repo**; falta que Ilich la aporte.
- **Lo que NO se puede afirmar:** “sin incidente”, “nunca expuesta” o cualquier
  conclusión sobre chats, terminales, logs o sistemas fuera del repositorio. No
  puedo confirmar por mi cuenta si la clave estuvo expuesta fuera del repo; eso
  solo lo puede responder Ilich con sus logs. La afirmación de seguridad fue
  retirada de paper, notas, README y documentos de estado.
- Evidencia de alcance:
  [`2026-12-19-secret-scan.md`](2026-12-19-secret-scan.md).

## 4. Provenance: 497 vs 488 y desglose de 798

`docs/audit/provenance-closure.csv` tiene **1,286 filas y 0 filas sin disposición
final**. Eso no significa 1,286 verificadas:

- **Verificadas mecánicamente:** 324 literal + 164 rounded = **488/1,286 =
  37.95% (citar 38%)**.
- **No verificadas mecánicamente:** **798** = 359 `derived`, 28 `measured`, 288
  `definition_parameter`, 68 `reference`, 38 `estimate`, 13 `historical`, 4
  `errata_p5`. Las débiles por construcción son **38 estimaciones** y **13
  históricas**.
- **497 vs 488:** el checker mecánico da 497 literal+rounded; 9 filas se degradan
  en la tabla de cierre: 7 a `estimate` (`525,526,527,803,1304,1306,1321`; runtime
  `~`/`Estimated`/`6.5M`) y 2 a `definition_parameter` (`1790,1791`; fragmentos
  `10`/`000` de `10 000`). Por eso los verificados finales son 488, no 497.
- “0 unresolved” es una afirmación de **disposición**, no de verificación. Los
  documentos públicos (`README`, notas v0.3.0, estado) citan ahora el 38%.

## 5. 3.994 s: ejecuciones, rango, entorno y circuito

- **Circuito:** V3/M4b, 94,438 constraints. **No es M4d** (4,827) y no es una
  medición de M4d.
- **Ejecuciones:** 5 (run 1 3.775 s; run 2 3.994 s; run 3 3.993 s; run 4 4.001 s;
  run 5 4.009 s). Mediana **3.994 s**, rango **3.775–4.009 s**; que la mediana
  coincida con el run 2 no la convierte en una sola ejecución.
- **Entorno:** Intel Core i5-8500, 6 CPU, 15 GiB RAM; Linux Mint 21.3 (Virginia);
  kernel 5.15.0-204-generic; rustc/cargo 1.94.1; UT/C 2026-12-17T15:32:05Z.
- **Fuente:** `docs/audit/evidence/2026-12-17-m4b-prove.md` (líneas 3, 5, 82–89) y
  `.csv`. El tiempo no está en `src/zk/scripts/m4b_output.txt`; la cita se corrigió
  a `m4b-prove.md`.

## 6. Lista de comprobación del paper

| Punto | Estado | Evidencia/ubicación actual |
|---|---|---|
| Cada número de portada con etiqueta V3 o M4d | **OK** | abstract L43: M4d 4,827; V3 94,438/3.994/128 B; M4d verifier; Fuji run |
| “sin epoch / sin admisión” falsas corregidas | **OK, con alcance** | L1342 y L1427 se refieren a phase-2; L1344/L1338 documentan el run separado 2026-12-16; no queda la afirmación global |
| Líneas P-18 (999/1009/1011/1380/1384/1396) dicen modelo, no función del contrato | **OK** | en el paper actual los equivalentes son L1000/L1010/L1012/L1409/L1413/L1425; L1010: “model parameters… delivered data layer adjudicates and reports, and does not move funds”; L1413: “v1 does not implement” |
| Un solo validador, token de prueba, sin auditoría externa | **OK** | L1344: single-validator, development key, mock token, no independent audit; L1504; L1549–1550 |
| Lean: 7 teoremas como modelos algebraicos, no protocolo | **OK** | L1321: seven theorems over three small models, not formalization; L1554 |
| Declaración de uso de IA | **OK** | L1271–1273 |

## 7. Estado de `reanchor-batch.md`

| # | Punto | Estado 2026-12-19 |
|---|---|---|
| 1 | `content-audit-pending.md:515` “An independent agent” | **Cerrado en texto** (commit `2f5d0ed`): “A separate analysis run with another AI model instance under the same author…” |
| 2 | `content-audit-pending.md:1741` enlace a `handoff.md` | **Cerrado en texto** (mismo commit): el worksheet se declara durable y sin handoff separado |
| 3 | `audit-gate.sh:114` comentario de `session-report` | **Cerrado en texto** (mismo commit): “un recuento previo no versionado” |
| 4 | Paper P-18 y wording “Verified” (1346/1542) | **Cerrado en texto**: P-18 verificado; L1369 ahora “38 scripted outputs”; L1609 distingue scripted vs definiciones/estimaciones/modelos |
| 5 | AI disclosure | **Cerrado** (README + L1271) |
| 6 | Hashes de scripts/lock | **Pendiente del ancla única**; G2/G3 pasan, pero los sellos deben rehacerse en el lote |
| 7 | G3 35/38 | **Cerrado** (38/38, `COMPARED 38 DIFFERENCES 0`) |
| 8 | OTS | **Pendiente**; `.ots` actual atestigua un root anterior (`9ed62b81…`) y debe archivarse |

No se ancló: G10/G11 siguen FAIL porque el paper, registro, `audit-gate.sh`,
`content-audit-pending.md` y el ancla no están en el mismo commit sellado.

## 8. Halmos — tabla de frontera

Se usó `AVIPInvariantsKeep`, `--function invariant_everyValidatorIsBacked`,
`--loop 1`, solver Z3, copia temporal, 30 min por celda como máximo. Las celdas
2×1 y 2×2 muestran que el corte aparece ya a 2 actores; no hay counterexample, es
TIMEOUT/no veredicto.

| Actores | Profundidad | Veredicto | Paths/tiempo | Presupuesto |
|---:|---:|---|---|---|
| 1 | 1 | **PASS** | 62 paths, 7.39 s | completado |
| 1 | 2 | **PASS** (corrida con log) | 3,253 paths, 285.73 s | completado |
| 2 | 1 | **TIMEOUT** (Halmos interno) | 351 paths, 307.83 s; 0 passed/1 failed por timeout | <30 min |
| 2 | 2 | **sin veredicto** | proceso detenido a ~32 min; sin PASS/FAIL | 30 min |
| 3 | 1 | **TIMEOUT** (Halmos interno) | 401 paths, 309.33 s; 0 passed/1 failed por timeout | <30 min |
| 3 | 2 | **sin veredicto** | proceso detenido a ~31 min; sin PASS/FAIL | 30 min |
| 5 | 2 | sin veredicto | corrida previa >1 h, detenida | fuera de la tabla recomendada |

La tabla no prueba seguridad; muestra dónde se corta Halmos. La decisión sobre
aceptar el alcance acotado o mantener el requisito de 5 actores queda para Ilich y
debe registrarse como DEC-13 (o siguiente) antes del ancla.

## 9. Lo que sigue bloqueado por decisión

- Sin ancla, push ni depósito.
- Pendiente: decisión Halmos y registro DEC; confirmación de fecha de gitleaks
  8.30.1; confirmación de Ilich sobre exposición fuera del repo; ancla única/OTS.
