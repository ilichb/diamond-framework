# ORCH-002 — estado de progreso (2026-12-17)

**Base de trabajo:** `audit/gap01-numbers`, commit `53dfbb1` + opción 2 de G3
(ejecutada el 2026-12-17). **No es un cierre de v0.3.0.**
El plan completo es `diamond-protocol/docs/v0.3.0-audit-orchestration-plan.md`.
**DOI v0.3.0 reservado:** `10.5281/zenodo.25340637` (depósito manual pendiente);
ver `2026-12-17-diamond-status.md` para el veredicto de preparación arXiv.

## Resumen ejecutivo

Cerrados en esta secuencia: **hueco 1** (números/procedencia, con residuo
declarado), **hueco 2** (determinismo 35/38: declaración + opción 2 de
cobertura G3) y **hueco 3** (`SafeForkTest` con RPC). El resto de ORCH-002 sigue
abierto: edición del paper v0.3.0, regeneración del registro, 4 discrepancias
de P5, R1CS, fixture override y anclaje/OTS final.

## Fases del plan

| Fase | Estado | Evidencia / pendiente |
|---|---|---|
| P0 congelar y respaldar | **Parcial** | Repo clonado, bundle y restauración verificados (`ots-backup-2026-12-09`); gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos; fecha no versionada; backup cifrado no auditado |
| P1 baseline automático | **Casi** | Foundry 355/0/0 con RPC y 354/0/1 offline; determinismo 38/38 con `COMPARED 38 DIFFERENCES 0`; Fuji documentado (`fuji-20261216.md`); `dgate` 17/17 antes de la opción 2, G11 pendiente de re-anclaje |
| P2 auditorías AUD-01…06 | **Parcial** | Ver tabla siguiente |
| P3 triage y reproducción | **No cerrado** | Triage final de ORCH-002 y findings pendientes |
| P4 remediation | **Parcial** | Clase A aplicada (X1/X3, comprobador, etiquetas, SafeFork); clase B pendiente en P5 |
| P5 edición única + release | **Abierto** | Opción 2 de G3 ejecutada (38/38, G3 PASS); paper sigue v0.2.3; paper v0.3.0, DOI/PDF, ancla y OTS pendientes |

## Workstreams AUD

| Workstream | Estado | Hecho | Pendiente |
|---|---|---|---|
| AUD-01 Matemáticas y claims | **Parcial** | Provenance **cerrado**: 1,286/1,286 disposiciones, 0 unresolved; 488 verificados; 4 errata P5; 49 clasificados; transformaciones/etiquetas | Regenerar `claim-registry` con tokenizador ampliado; aplicar 4 errata en P5 |
| AUD-02 ZK, R1CS y ceremonia | **Parcial** | 3.9 s medido con entorno; M4d 4,827 verificado; Halmos **PASS acotado 1 actor**, 5 actores abierto; V3/M4d en nota P5 | R1CS sin decisión; `statement-freeze` candidato; paper sin corregir; fixture override sin auditoría; Halmos 5 actores |
| AUD-03 Contratos, tokens y tests | **Parcial** | Foundry 355/0/0 con RPC; 354/0/1 offline; B-9 cerrado; ORCH-001/estático documentados y triaje de los 8 Medium/High | Posibles hallazgos ORCH-001/limitaciones de token/sink y gas de admisión (395,255 vs. nueva medición) pendientes de disposición final; no tocar fixes de protocolo en P5 |
| AUD-04 Evidencia Fuji | **Parcial** | Run 2026-12-16 documentado con direcciones, hashes y estado; sin tx nuevas | Relectura independiente/hash-by-hash si se exige para el cierre final; distinguir deployment original `0x8DE8…` del nuevo `0x7705…` |
| AUD-05 Reproducibilidad, backups y claves | **Parcial** | G3 38/38 ejecutado (`COMPARED 38 DIFFERENCES 0`); clon limpio y bundle verificados; X1 por índice de digests; índice 21 archivos sin nombres sensibles; gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos | Anclaje/OTS final; backup cifrado de claves; verificar que no hay secretos |
| AUD-06 Paper y v0.3.0 | **Parcial** | Paper v0.3.0 aplicado; registro 1,332; PDF/notas/metadatos; G4/X2 PASS | Anclaje/OTS; Halmos 5 actores abierto; depósito manual |

## Gates G-Aud

| Gate | Estado |
|---|---|
| G-Aud-1 0 Critical/High abiertos | **No declarado**; triaje y disposición final pendientes |
| G-Aud-2 0 claims sin procedencia/etiqueta | **Sí a nivel de disposición**: 1,286/1,286 con disposición final, 0 unresolved; 488 verificados mecánicos; 4 errata P5 |
| G-Aud-3 0 contradicciones V3/M4d | Evidencia lista (94,438/3.9 V3; 4,827/306,253 M4d; 286,144 V3); **paper aún v0.2.3** |
| G-Aud-4 354/0/1; skip justificado | **Cumplido offline** (354/0/1) y con RPC 355/0/0; deep/Halmos documentados en `audit-readiness.md` |
| G-Aud-5 0 ORCH-001 sin fix/limitación | **Parcial**: triaje y tests en `SlitherTriage.t.sol`; disposición final de limitaciones pendiente |
| G-Aud-6 Fuji verificable | **Documentado**; relectura independiente final pendiente |
| G-Aud-7 backup+restore+claves | **Parcial**: bundle/restore sí; gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos; backup cifrado no auditado |
| G-Aud-8 dgate 11/11; versión/DOI/PDF/OTS | G1–G10 y G3 38/38 PASS; **G11 pendiente hasta re-anclar**; versión/DOI/PDF/OTS abiertos |
| G-Aud-9 paper y README sin claims viejos | **No**: paper v0.2.3 y 4 discrepancias |
| G-Aud-10 0 metodología de agentes en repo | **Cumplido** en el repo público; informes de orquestación en kit privado |

## Huecos cerrados en esta secuencia

1. **Hueco 1 — números/procedencia:** cerrado a nivel de análisis con residuo
   declarado; `tools/provenance_check.py` público; 4 discrepancias a P5.
2. **Hueco 2 — determinismo:** opción 1 declarada en README/open-items; opción 2
   implementada y ejecutada: `run_all.sh --compare`, 38 scripts, `COMPARED 38
   DIFFERENCES 0`; G3 exige cobertura 38; re-anclaje pendiente P5.
3. **Hueco 3 — `SafeForkTest`:** cerrado; con RPC 355/0/0 y sin RPC 354/0/1;
   B-9 actualizado.

## Pendiente inmediato

- Terminar la corrida 38/38, actualizar `README` (G3 exige cobertura 38) y
  re-anclar si se decide cerrar P5.
- **El anclaje/OTS final no se ha ejecutado**: el paper sigue v0.2.3 y quedan
  P5 (paper v0.3.0, release/DOI, registro regenerado) y otros pendientes; anclar
  ahora sellaría el estado actual y obligaría a un segundo anclaje. G11 queda
  en FAIL hasta ese re-anclaje; G3 ya está en PASS con cobertura 38/38.
