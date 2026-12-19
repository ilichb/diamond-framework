# Cobertura de registro — provenance cerrado (2026-12-18)

**Estado:** cerrado con **1,286/1,286 filas con disposición final y 0
unresolved**. La fuente canónica es `docs/audit/provenance-closure.csv` y el
informe `docs/audit/evidence/2026-12-18-provenance-closure.md`.
La métrica se llama **cobertura de registro**, no «procedencia auditada».

## Cierre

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

- **Verificados mecánicos:** 324 + 164 = **488 (488/1,286 = 37.95%; citar 38%)**. El checker mecánico reporta
  **497/1,286** literal+rounded; 9 filas se degradan a `estimate` o
  `definition_parameter` por ser estimaciones (`~`/`Estimated`) o fragmentos de
  tokenización. No se cuentan como verificados.
- **Derivación/definición/medida/referencia/estimación/histórico:** 798 filas.
- **4 errata P5:** `43` (`26.6`→`26.55`), `711` (`4.8e-16`→`<1e-14`), `902` y
  `1431` (`3.9 s`→mediana `3.994 s`, rango `3.775–4.009 s`, 5 corridas; corregir
  la cita a `m4b_output.txt`).
- **Conjunto principal (355):** 146 `verified_literal`, 64 `verified_rounded`,
  53 `definition_parameter`, 38 `derived`, 8 `measured`, 16 `reference`,
  26 `estimate`, 4 `errata_p5`. El checker mecánico deja 142 pendientes de
  etiqueta/mapeo, pero **todas tienen disposición final**; no hay filas
  `unresolved`.
- **F-log:** la cadena F-NNN se lee desde `docs/audit/numerical-verification.md`;
  F-013 `8.8537` y F-019 `694` son `historical`; F-019 `8.7679` se re-deriva.
- **Mapper/transformaciones:** `tools/provenance-map.csv` incluye mantisas
  científicas, transformaciones de unidades (`×1e10`, `×1e-6`, etc.) y etiquetas.
- **No prueba:** el checker no prueba que la raíz comprometa el tensor real; eso
  sigue siendo el fraud proof de la capa de datos (A7). `verified_*` = coincidencia
  mecánica con salida comprometida y etiqueta anclada; no «auditado».

El antiguo `docs/audit/provenance-main-dispositions.csv` (154 pendientes, 2026-12-17)
queda superseded por `docs/audit/provenance-closure.csv`.
