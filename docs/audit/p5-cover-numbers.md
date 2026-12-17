# P5 — números de portada: circuito y texto de corrección

**Clase A**, borrador para la edición única P5. **No editado `main.tex`.**

## Etiquetas de circuito

| Número | Circuito / llave | Artefacto | Estado |
|---|---|---|---|
| **94,438** restricciones | V3 (M4b) | `src/zk/scripts/m4b_output.txt:11` | verificado; **no** es el circuito instalado |
| **3.9 s** prove | V3 (M4b) | `src/zk/README.md:43` (duración por stderr) | observación sin entorno documentado |
| **286,144** gas | V3, llave no instalable | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md` | verificado como histórico V3 |
| **306,253** gas | M4d, llave instalada | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/logs/manager_admit_m4d.txt:14` | verificado |
| **4,827** restricciones | M4d, circuito instalado | `docs/audit/audit-2026-10-20-in-progress.md:119`; `integrations/avalanche/test/M4dRealKey.t.sol:40` | medición de auditoría; sin output crudo `m4d` en `src/zk/scripts/` |

El paper v0.2.3 mezcla cifras de V3 y M4d: 94,438 y 3.9 s son de V3/M4b;
el registry instala M4d, con 4,827 restricciones; 286,144 gas es de la llave V3
(no instalable) y 306,253 gas de la llave M4d instalada.

## Texto de corrección propuesto para P5

> The constraint count and proving time reported in this section belong to the
> V3/M4b circuit (94,438 constraints; 3.9 s observed in one development run).
> The circuit installed by the deployed registry is M4d, with 4,827 constraints.
> The 286,144 gas figure is for the retired V3 key and is not installable; the
> deployed M4d path measures 306,253 gas. The two keys are not interchangeable;
> figures are labelled by circuit.

## 3.9 s — entorno o redacción alternativa

No hay entorno de medición documentado (CPU, RAM, sistema, versión de
herramientas) en el artefacto; `src/zk/README.md:43` solo dice que la duración
salió por stderr y que es «load-dependent». Por tanto:

> **Redacción alternativa si no se repite la medición:** "A single M4b proving
> run reported 3.9 s on the development machine (stderr; setup 6.6 s, verify
> 1.3 ms). This is an observation, not a deterministic benchmark: the run does
> not record CPU, RAM, OS or toolchain versions. Do not treat 3.9 s as a
> portable constant; re-measure on a described machine before using it as a
> reproducibility claim."

Si se repite la medición, registrar CPU, RAM, sistema, versión de Rust/cargo,
commit y comando; guardar stdout/stderr. Hasta entonces, 3.9 s es **medida con
entorno no documentado**, no un valor determinista.

## F-013 / F-019

- F-013 `8.8537`: no aparece en la salida vigente `clique_spectra_output.txt`
  (más cercano 8.9443); se etiqueta **evidencia histórica** en
  `docs/audit/flog-historical-evidence.csv`; no se presenta como salida actual.
- F-019 `8.7679`: **sí** está en la salida vigente (`max_statistic_output.txt:14`,
  `calibration_modularity_output.txt:8`); se re-deriva de ahí.
- F-019 `694`: solo aparece en la nota de F-019 (degree cap); se etiqueta
  **histórica**.
