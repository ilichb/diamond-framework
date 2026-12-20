# Cierre Diamond Framework v0.3.0 — plan de orquestación

**Fecha:** 2026-12-18. **Base:** `audit/gap01-numbers`, commits `53dfbb1`..`69395ba`
+ correcciones de estado/unidades pendientes de commit. **DOI v0.3.0 reservado:**
`10.5281/zenodo.25340637`; depósito manual lo hace Ilich. **Sin anclaje ni push.**

## Objetivo

Cerrar antes de v0.3.0: provenance con disposición completa, Halmos con resultado
real (no timeout disfrazado), evidencia Fuji/tests/deep/Halmos/Lean/AI en el
paper, decisiones R1CS/fixture/ORCH-001, registro/claim pointers, paper v0.3.0,
PDF/metadatos y un único anclaje + OTS. Las claves **no** están expuestas; no se
tratan como incidente.

## Frentes en paralelo (scopes disjuntos)

| Frente | Responsable | Scope de escritura | Entregable |
|---|---|---|---|
| A. Provenance | agente `provenance` | `tools/provenance_check.py`, `tools/provenance-map.csv`, `docs/audit/provenance-closure.csv`, `docs/audit/evidence/2026-12-18-provenance-closure.md` | 1,286 filas con disposición explícita; `unresolved=0`; 4 discrepancias clasificadas; no tocar paper/sellados |
| B. Halmos | agente `halmos` | `docs/audit/evidence/2026-12-18-halmos.md`, `docs/audit/test-registry/TR-001.md` | PASS real de Halmos (completo o alcance explícito, nunca timeout como éxito); comandos, salida, límites |
| C. Inputs paper | agente `paper-inputs` | `docs/audit/evidence/2026-12-18-paper-inputs.md` | Texto/evidencia exacta para Fuji, tests, deep, Halmos, Lean, AI disclosure, 3.994, 4,827, `<1e-14`, 26.55, V3/M4d |
| D. Release/decisiones | agente `release-plan` | `docs/audit/evidence/2026-12-18-p5-release-plan.md`, `docs/audit/evidence/2026-12-18-open-decisions.md` | Checklist P5, DOI/PDF/ancla/OTS, decisiones R1CS/fixture/ORCH-001, riesgos |

**Integración (hilo principal, en secuencia):** A y B en paralelo; C y D en
paralelo; luego edición única del paper v0.3.0 con C, decisiones con D,
regeneración del registro, build/PDF, anclaje y OTS finales.

## Secuencia lógica (sin bloqueos)

1. **Baseline:** commit de correcciones de estado/unidades; rama limpia.
2. **A + B en paralelo:** provenance y Halmos. No dependen del paper.
3. **C + D en paralelo:** inputs del paper y plan de release/decisiones.
4. **Integración editorial:** aplicar C al paper v0.3.0; resolver las cuatro
   discrepancias; incluir Fuji/tests/deep/Halmos/Lean/AI; decidir R1CS/fixture/
   ORCH-001; actualizar `CITATION.cff`, `.zenodo.json`, badge y notas con
   `10.5281/zenodo.25340637`.
5. **Registro:** regenerar claim pointers/transformaciones con el tokenizador
   ampliado; verificar `dgate numbers` y `dgate check`.
6. **Release:** PDF v0.3.0, notas, hashes; `fase0_anchor`/`dgate anchor`;
   `ots stamp`; recibo en `docs/audit/anchor-receipts.md`; un único anclaje.
7. **Gates finales:** `audit-gate.sh` 11/11, `dgate` 17/17, suite offline,
   clon limpio, bundle/restore, estado final.

## Criterios de aceptación

- Provenance: **0 unresolved**; cada fila `verified_literal|verified_rounded|
  derived|measured|definition_parameter|reference|estimate|historical|errata-P5`;
  4 errata identificadas con texto de corrección.
- Halmos: resultado **PASS** con alcance declarado (idealmente 5 actores); si es
  acotado, consta claramente y no se presenta como prueba completa. Ningún
  timeout se llama PASS.
- Paper: v0.3.0 con las secciones/etiquetas y DOI; sin claims nuevos sin script.
- Custodia: un solo ancla/OTS; `PASS=11 FAIL=0`; bundle/restore.
- Claves: gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos; 2026-12-14; no se afirma "sin incidente".

## Estado de partida

- Provenance actual: 412/1,286 literal+redondeo; 149 pendientes del conjunto
  principal; 303 `needs_label` globales. **No es estado final.**
- Halmos: 1 actor/prof. 2/loop 1 dio PASS (evidencia temporal, no guardada);
  5 actores no cerraba con Z3/Yices. **No es estado final.**
- Paper: v0.2.3; DOI v0.3.0 reservado; sin edición P5 ni anclaje.
