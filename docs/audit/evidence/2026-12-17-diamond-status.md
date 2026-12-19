# Diamond Framework — estado de progreso y preparación arXiv (2026-12-17)

**Snapshot:** `audit/gap01-numbers` `39e502f` (11 commits sobre `main`), más la
opción 2 de G3 ya ejecutada en ese commit. **Sin anclaje ni push.**
**DOI v0.3.0 reservado por Ilich:** `10.5281/zenodo.25340637` (depósito manual
pendiente; el registro devuelve HTTP 403 sin autenticación). DOI v0.2.3 publicado:
`10.5281/zenodo.23931553`; concepto: `10.5281/zenodo.23268373`.

## Veredicto

**No está listo para arXiv.** El código y la evidencia han avanzado bastante
desde v0.2.3, pero el paper sigue en v0.2.3, hay claims sin respaldo mecánico y
Halmos no está concluido. Sí se puede preparar el paquete v0.3.0 de Zenodo con
las limitaciones declaradas; no presentarlo como paper de arXiv hasta cerrar
los puntos de la sección final.

## Evidencia nueva desde v0.2.3

| Área | Estado real | Evidencia |
|---|---|---|
| Fuji end-to-end 2026-12-16 | **Ejecutado y documentado**: nuevo registry/vault/manager, epoch 0, admisión, negativos, slash 2-de-3; key de desarrollo, mock token, un validador | `docs/audit/fuji-20261216.md` |
| Foundry | **355 passed / 0 failed / 0 skipped** con RPC; **354/0/1** offline; 16 suites | `2026-12-17-safefork-gap3.md`; `forge test` |
| Deep invariant profile | **24 passed / 0 failed** a runs=512, depth=256; la medición de acciones efectivas es muestra 20/11, no agregado; es fuzzing, no prueba | `docs/audit/test-registry/TR-003.md` |
| Halmos | **PASS acotado real (1 actor, prof. 2, loop 1, Z3)**: 3,253 paths, 285.73 s, exit 0, bounds []; modelo completo de **5 actores abierto** (Z3/Yices >40 min, sin veredicto) | `docs/audit/evidence/2026-12-18-halmos.md`; `TR-001.md` |
| Lean | **7 teoremas** de modelos algebraicos; `lake build` limpio (18,415 jobs), sin `sorry`, axiomas permitidos; repo separado `ilichb/diamond-lean`; no formaliza protocolo/RMT/circuito/contratos | `~/Escritorio/diamond-lean`; `./scripts/check.sh` 2026-12-17 |
| AI disclosure | **En README**, aprobada 2026-12-11; **no está en el paper** | `README.md` §AI-use disclosure |
| Determinismo | **38/38** salidas comparadas byte a byte, `COMPARED 38 DIFFERENCES 0`; G3 exige cobertura 38; G11 pendiente de re-anclaje | `verification/fase1_determinism_evidence.txt`; `2026-12-17-determinism-gap2.md` |
| M4d / M4b | M4d 4,827 restricciones verificadas con fixture sin cambios; M4b/V3 prove medido: mediana 3.994 s, rango 3.775–4.009 s; 94,438 restricciones V3; 286,144 gas V3; 306,253 M4d | `2026-12-17-m4d-constraints.md`; `2026-12-17-m4b-prove.md`; `p5-cover-numbers.md` |
| Provenance | **Cerrado**: 1,286/1,286 filas con disposición, **0 unresolved**; 488 verificados (324 literal + 164 rounded); 798 derivación/definición/medida/referencia/estimación/histórico; 4 errata P5 | `docs/audit/provenance-closure.csv`; `docs/audit/evidence/2026-12-18-provenance-closure.md` |

## Lo que queda fuera o no está respaldado por script/test

1. **Paper v0.3.0:** `main.tex` sigue siendo v0.2.3; inputs verificados listos en
   `docs/audit/evidence/2026-12-18-paper-inputs.md`, pero aún no aplicados
   (Fuji, tests, deep, Halmos, Lean, AI, V3/M4d).
2. **4 discrepancias P5:** `26.6` (precisión), `4.8e-16` (no está en la salida),
   `3.9 s` citado contra `m4b_output.txt` (no contiene el tiempo). Ver
   `2026-12-17-determinism-gap2.md` y `gap01-49-classification.csv`.
3. **Provenance cerrado:** 1,286/1,286 con disposición y **0 unresolved**; el
   checker mecánico da 497 literal+rounded y 142 pendientes en el conjunto
   principal, todos clasificados en la tabla de cierre. Las 4 errata P5 son
   `43`, `711`, `902`, `1431`.
4. **Halmos no concluido:** no puede escribirse “Halmos passed” ni “verificado
   simbólicamente”; si entra en v0.3.0 debe ir como **undecided/timeout**, con
   TR-001. Deep debe ir como **fuzzing con muestra 20/11**, no como tasa
   agregada. Lean como **7 modelos algebraicos**, no como verificación del
   protocolo.
5. **R1CS:** `feat/r1cs-freeze` (serializador determinista y digest candidato
   M4d) está sin fusionar/decisión; `2026-12-18-open-decisions.md` recomienda
   excluirlo de v0.3.0 y mantenerlo candidato; no está en el paper actual.
6. **Fixture M4D_VALIDATOR:** el run Fuji usó el override; falta auditoría de
   cierre del fixture y del cambio de statement root.
7. **ORCH-001 / limitaciones token/sink:** RT-01…RT-07 documentados; no hay
   fixes de protocolo ni disposición final en el paper.
8. **Claves:** no expuestas; sin incidente. No hay backup cifrado de claves verificado; no es bloqueo de este cierre.
9. **Release/ancla:** no hay paper v0.3.0, PDF, notas v0.3.0 ni depósito; G11
   queda en FAIL hasta re-anclar; el `.ots` actual no atestigua el root vigente y
   debe archivarse; OTS final no ejecutado. DOI 25340637 reservado, no confirmado.
10. **Alcance externo:** sin auditoría externa, sin mainnet, sin ceremonia,
    verifier de desarrollo, un solo validador en Fuji, sin transporte.

## Qué falta para arXiv (propuesta)

1. Edición única del paper v0.3.0 con: Fuji, tests (355/0/0 con RPC; 354/0/1
   offline), deep (muestra, no agregado), **Halmos como no concluido**, Lean
   (7 modelos, repo separado), AI disclosure, 4 correcciones y etiquetas
   V3/M4d/4,827/3.994.
2. Decidir y declarar los 154 pendientes y los 310 `needs_label`; no
   presentarlos como verificados.
3. Decidir R1CS, fixture override y ORCH-001/limitaciones token/sink.
4. Regenerar registro/claim pointers tras la edición; un solo anclaje + OTS.
5. Actualizar `CITATION.cff`, `.zenodo.json`, badge, notas y PDF con
   `10.5281/zenodo.25340637`; el depósito Zenodo lo hace Ilich.
