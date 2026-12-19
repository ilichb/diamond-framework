# Diamond Framework — estado de progreso y preparación arXiv (2026-12-17)

**Snapshot:** `audit/gap01-numbers` `ee6cf88` (paper v0.3.0 aplicado, registro
1,332 filas, PDF congelado). **Sin anclaje ni push.**
**DOI v0.3.0 reservado por Ilich:** `10.5281/zenodo.25340637` (depósito manual
pendiente; el registro devuelve HTTP 403 sin autenticación). DOI v0.2.3 publicado:
`10.5281/zenodo.23931553`; concepto: `10.5281/zenodo.23268373`.

## Veredicto

**Entrega v0.3.0 preparada; no cerrada para arXiv.** El paper v0.3.0, el
registro remapeado (1,332 filas, `dgate numbers` OK), el PDF congelado y las
notas están en la rama. **Halmos de 5 actores sigue abierto**: solo hay PASS
acotado de 1 actor. Faltan el ancla/OTS único y el depósito manual. No presentar
como arXiv-ready hasta cerrar el modelo de 5 actores y el ancla.

## Evidencia nueva desde v0.2.3

| Área | Estado real | Evidencia |
|---|---|---|
| Fuji end-to-end 2026-12-16 | **Ejecutado y documentado**: nuevo registry/vault/manager, epoch 0, admisión, negativos, slash 2-de-3; key de desarrollo, mock token, un validador | `docs/audit/fuji-20261216.md` |
| Foundry | **355 passed / 0 failed / 0 skipped** con RPC; **354/0/1** offline; 16 suites | `2026-12-17-safefork-gap3.md`; `forge test` |
| Deep invariant profile | **24 passed / 0 failed** a runs=512, depth=256; la medición de acciones efectivas es muestra 20/11, no agregado; es fuzzing, no prueba | `docs/audit/test-registry/TR-003.md` |
| Halmos | **PASS acotado real (1 actor, prof. 2, loop 1, Z3)**: 3,253 paths, 285.73 s, exit 0, bounds []; modelo completo de **5 actores abierto**; corrida larga Z3 6 hilos >1 h sin veredicto | `docs/audit/evidence/2026-12-18-halmos.md`; `TR-001.md` |
| Lean | **7 teoremas** de modelos algebraicos; `lake build` limpio (18,415 jobs), sin `sorry`, axiomas permitidos; repo separado `ilichb/diamond-lean`; no formaliza protocolo/RMT/circuito/contratos | `~/Escritorio/diamond-lean`; `./scripts/check.sh` 2026-12-17 |
| AI disclosure | **En README y en el paper** (subsección AI-use Disclosure) | `README.md` §AI-use disclosure; `docs/paper/main.tex` |
| Determinismo | **38/38** salidas comparadas byte a byte, `COMPARED 38 DIFFERENCES 0`; G3 exige cobertura 38; G11 pendiente de re-anclaje | `verification/fase1_determinism_evidence.txt`; `2026-12-17-determinism-gap2.md` |
| M4d / M4b | M4d 4,827 restricciones (instalado); V3/M4b 94,438; prove mediano 3.994 s (rango 3.775–4.009, 5 corridas); gas M4d 306,253 cold / 247,211 warm; gas V3 286,144 cold | `2026-12-17-m4d-constraints.md`; `2026-12-17-m4b-prove.md`; `p5-cover-numbers.md` |
| Provenance | **Cerrado**: 1,286/1,286 filas con disposición, **0 unresolved**; 488 verificados (324 literal + 164 rounded); 798 derivación/definición/medida/referencia/estimación/histórico; 4 errata P5 | `docs/audit/provenance-closure.csv`; `docs/audit/evidence/2026-12-18-provenance-closure.md` |

## Lo que queda fuera o no está respaldado por script/test

1. **Paper v0.3.0:** aplicado y compilado (46 pp). El registro se remapeó a
   1,332 filas y `dgate numbers` da cobertura OK (1,329 claims); G4 y X2 PASS.
   Queda el re-anclaje (G10/G11).
2. **4 discrepancias P5:** aplicadas en el paper (26.55; <1e-14; 3.994 mediana/
rango con cita a `m4b-prove.md`). Quedan registradas como `errata_p5` en la
tabla de cierre; no se presentan como verificadas mecánicamente.
3. **Provenance cerrado:** 1,286/1,286 con disposición y **0 unresolved**; el
   checker mecánico da 497 literal+rounded y 142 pendientes en el conjunto
   principal, todos clasificados en la tabla de cierre. Las 4 errata P5 son
   `43`, `711`, `902`, `1431`.
4. **Halmos 5 actores abierto:** el paper solo afirma PASS acotado de 1 actor;
   no puede escribirse “Halmos passed” ni “verificado simbólicamente” para el
   modelo completo. Deep es fuzzing con muestra 20/11, no agregado; Lean son 7
   modelos algebraicos separados, no el protocolo.
5. **R1CS:** `feat/r1cs-freeze` queda excluido de v0.3.0 como candidato no
   congelado y declarado en Release Scope; no se presenta como congelado.
6. **Fixture M4D_VALIDATOR:** el run Fuji usó el override; el paper lo declara;
   el fixture por defecto sigue intacto. La auditoría de cierre del override
   sigue pendiente.
7. **ORCH-001 / limitaciones token/sink:** RT-01…RT-07 declarados en el paper
   (Token, Sink and Harness Assumptions); no hay fixes de protocolo.
8. **Claves:** gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos de claves privadas/tokens de GitHub; fecha no versionada. El CI del repo es informativo y `--no-git`; no prueba ausencia de exposición externa. No hay backup cifrado de claves verificado; no es bloqueo de este cierre.
9. **Release/ancla:** paper v0.3.0, PDF, notas y metadatos están congelados; G10
   y G11 fallan hasta el re-anclaje; el `.ots` actual no atestigua el root
   vigente y debe archivarse; el OTS final no se ha ejecutado. DOI 25340637
   reservado; el depósito manual sigue pendiente.
10. **Alcance externo:** sin auditoría externa, sin mainnet, sin ceremonia,
    verifier de desarrollo, un solo validador en Fuji, sin transporte.

## Qué falta para arXiv (propuesta)

1. Cerrar el modelo Halmos de 5 actores (o declarar formalmente el alcance
   acotado; hoy está abierto).
2. Re-anclar una sola vez y sellar el OTS; verificar G10/G11 y el gate completo.
3. Confirmar el DOI y hacer el depósito manual; registrar la publicación.
4. Mantener R1CS/fixture/ORCH-001 como exclusiones/limitaciones declaradas y no
   convertirlas en claims nuevos.
5. No presentar el paquete como arXiv-ready hasta que Halmos 5 actores y el
   ancla estén cerrados.
