# P5 — números de portada: circuito y texto de corrección

**Clase A**, borrador para la edición única P5. **No editado `main.tex`.**

## Etiquetas de circuito

| Número | Circuito / llave | Artefacto | Estado |
|---|---|---|---|
| **94,438** restricciones | V3 (M4b) | `src/zk/scripts/m4b_output.txt:11` | verificado; **no** es el circuito instalado |
| **3.9 s** prove | V3 (M4b) | `docs/audit/evidence/2026-12-17-m4b-prove.md`; `src/zk/README.md:43` | **medido 2026-12-17**: 5 corridas, mediana 3.994 s, rango 3.775–4.009 s; entorno documentado |
| **286,144** gas | V3, llave no instalable | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md` | verificado como histórico V3 |
| **306,253** gas | M4d, llave instalada | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/logs/manager_admit_m4d.txt:14` | verificado |
| **4,827** restricciones | M4d, circuito instalado | `docs/audit/evidence/2026-12-17-m4d-constraints.md`; `docs/audit/audit-2026-10-20-in-progress.md:119` | verificado; fixture sin cambios (`172da317…`) |

El paper v0.2.3 mezcla cifras de V3 y M4d: 94,438 y 3.9 s son de V3/M4b;
el registry instala M4d, con 4,827 restricciones; 286,144 gas es de la llave V3
(no instalable) y 306,253 gas de la llave M4d instalada.

## Texto de corrección propuesto para P5

> The constraint count and proving time reported in this section belong to the
> V3/M4b circuit (94,438 constraints; M4b proving measured over 5 runs on an
> Intel Core i5-8500 / 15 GiB RAM / Linux Mint 21.3 host: median 3.994 s, range
> 3.775–4.009 s).
> The circuit installed by the deployed registry is M4d, with 4,827 constraints.
> The 286,144 gas figure is for the retired V3 key and is not installable; the
> deployed M4d path measures 306,253 gas. The two keys are not interchangeable;
> figures are labelled by circuit.

## 3.9 s — medición con entorno (2026-12-17)

Medición repetida con `tools/measure_m4b_prove.py --runs 5` en Intel Core
i5-8500 (6 CPU), 15 GiB RAM, Linux Mint 21.3, kernel 5.15.0-204, rustc/cargo
1.94.1, HEAD `58348c5`. Prove: **mediana 3.994 s**, rango **3.775–4.009 s**;
setup mediana 6.411 s; verify mediana 1.264 ms. Evidencia:
`docs/audit/evidence/2026-12-17-m4b-prove.{md,csv}` y stderr por corrida.

La cifra antigua de 3.9 s cae dentro del rango, pero no es la mediana. Por tanto:

> **Redacción para P5:** "On the described measurement machine (Intel Core
i5-8500, 15 GiB RAM, Linux Mint 21.3, rustc/cargo 1.94.1), five runs of the
M4b/V3 prover gave a median of 3.994 s (range 3.775–4.009 s). The earlier 3.9 s
single observation lies in that range; proving time is load-dependent and is
not a deterministic constant."

La medición ya no está pendiente; queda incorporar esta redacción y la
referencia de evidencia en P5.

## Rango y M4d verificados

- `4,827` restricciones de M4d: `docs/audit/evidence/2026-12-17-m4d-constraints.md`;
  el emisor oficial reproduce el recuento y el fixture queda byte-idéntico.
- `3.9 s`: evidencia de 5 corridas con entorno; la redacción antigua se sustituye
  por mediana/rango en P5.

## F-013 / F-019

- F-013 `8.8537`: no aparece en la salida vigente `clique_spectra_output.txt`
  (más cercano 8.9443); se etiqueta **evidencia histórica** en
  `docs/audit/flog-historical-evidence.csv`; no se presenta como salida actual.
- F-019 `8.7679`: **sí** está en la salida vigente (`max_statistic_output.txt:14`,
  `calibration_modularity_output.txt:8`); se re-deriva de ahí.
- F-019 `694`: solo aparece en la nota de F-019 (degree cap); se etiqueta
  **histórica**.
