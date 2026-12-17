# Cobertura de registro — hueco 1 (clase A)

**Fecha:** 2026-12-17. **Estado:** análisis; no anclado ni empujado.
La métrica se llama **cobertura de registro**, no «procedencia verificada».

## Conteos del comprobador público (`tools/provenance_check.py`)

```text
1,286 filas
literal 259 · rounded 150 · needs_label 310 · no_match 76 · ambiguous 72
uncheckable 416 · historical 2 · reference 1
```

`literal + rounded = 409/1,286` (31.8%); **310 tokens de ≤2 cifras quedan en
`needs_label`** y no se cuentan como verificados sin anclaje de etiqueta. La
estratificación por cifras significativas:

| Cifras | literal | rounded | needs_label |
|---|---:|---:|---:|
| ≤2 | 89 | 32 | 310 |
| 3 | 31 | 60 | 0 |
| ≥4 | 139 | 58 | 0 |

La prueba de perturbación previa (literal exacto, sin anclaje) dio falsa
aceptación 46/503 = 9.1% para ≤2 cifras y 0/134 y 0/213 para 3 y ≥4; con
`literal+rounded` fue 26.6% para ≤2 y 0% para 3 o más. Por eso el anclaje de
etiqueta es obligatorio en el comprobador.

## Conjunto principal

Definido como abstract (`L38–44`), contribuciones (`L75–86`), todas las tablas y
conclusión (`L1496–1571`); 355 tokens.

```text
literal 139 · rounded 62 · needs_label 78 · no_match 36 · ambiguous 13 · uncheckable 27
verificados literal/redondeo: 201/355 = 56.6%
pendientes: 154 (78 needs_label + 36 no_match + 13 ambiguous + 27 uncheckable)
```

La tabla completa con disposición está en
`docs/audit/provenance-main-dispositions.csv`. Al añadir el anclaje de etiqueta,
los pendientes suben de 94 a **154**; 78 son tokens de ≤2 cifras cuya etiqueta
no está anclada y no se cuentan como verificados.

## Ocho `no_match` originales

Los 8 quedan resueltos con la tabla de mapeos (`tools/provenance-map.csv`):
3.14, 1.08, 6.5M, 2.62, 3.54, 3.12, 1.25 y 0.050 pasan a `rounded` con su
transformación o salida declarada (`×1e8`, `×1e-6`, `6,500,000`, `×1e10`,
`×1e10`, `×1e10`, `×1e9`, `1/20`). No eran erratas del paper.

La fila 43 (`26.6`) queda `ambiguous`: `+0.2655` con 4 decimales no determina
el redondeo; hay que imprimir más dígitos o declarar el intervalo.

## F-013 / F-019

- F-013 `8.8537`: `historical` (la salida vigente no lo contiene; más cercano
  8.9443). F-013 `5.4`: `reference` (Sección 5.4; falso positivo del tokenizador).
- F-019 `8.7679`: `literal` en `max_statistic_output.txt:14`; se re-deriva.
- F-019 `694`: `historical` (degree cap; no está en las salidas vigentes).

## Números de portada

Ver `docs/audit/p5-cover-numbers.md` y
`docs/audit/flog-historical-evidence.csv`. 94,438 restricciones y 3.9 s son V3
(M4b); el registry instala M4d (4,827 restricciones); 286,144 gas es V3 (no
instalable); 306,253 gas es M4d. 3.9 s no tiene entorno documentado; se propone
redacción alternativa o repetición con entorno descrito.

## Decisiones y límites

- DEC-11: X1 por índice de digests; el gate imprime «índice solamente, contenido
  no verificable».
- DEC-12: X3 acepta `Conclusion` y lee `flog-status.csv`; el F-log no se edita.
- El comprobador no prueba que una raíz comprometa el tensor real; eso sigue
  siendo el fraud proof de la capa de datos (A7).
- Las 358 filas `in-text` se clasifican como definición/derivación y no se
  fuerzan a verificación mecánica; no cuentan como verificadas.
- `docs/audit/claim-registry.csv` (sellado) **no se editó**: las
  transformaciones y etiquetas viven en `tools/provenance-map.csv`; llevarlas
  a la columna del registro es clase B (regeneración + anclaje en P5).
- No hay anclaje, OTS ni push en este lote.
