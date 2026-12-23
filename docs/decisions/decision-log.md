# Decision log — Ilich Blanco

**Clase A.** Documento no sellado. No hay transcripciones, material comercial ni
material de subvenciones. Solo decisiones del owner, con fecha, motivo,
alternativas y evidencia.

## Esquema

El repositorio ya usa `DEC-1`…`DEC-5` en `docs/audit/fase4-decisions.md`. Para no
inventar una serie paralela, este log continúa con `DEC-6`…`DEC-13`:

| Propuesta | Entrada |
|---|---|
| D-001 | DEC-6 |
| D-002 | DEC-7 |
| D-003 | DEC-8 |
| D-004 | DEC-9 (abierta) |
| D-005 | DEC-10 (abierta) |

## DEC-6 · 2026-11-02 · Solicitud de cotización de auditoría: en pausa

**Decide:** Ilich Blanco.

**Motivo:** no desperdiciar la oportunidad; cerrar primero lo cerrable —CI, triage y
hallazgos conocidos— antes de pedir una cotización sobre una base móvil.

**Evidencia:** `docs/audit/audit-readiness.md`; `docs/audit/open-items.md`.

**Reabrir cuando:** se decida la línea base de auditoría (`DEC-9`).

## DEC-7 · 2026-12-09 · P-12(a) Rust al carril libre

**Decide:** Ilich Blanco.

**Alcance:** validación de `Epoch` en las dos copias Rust del data layer; no toca
circuito, statement, verifying key, ceremonia ni fichero sellado. Clase A.
**Recursos propios.** No implica financiación futura.

**Evidencia:** `docs/grants/team1-reserved-work.md`; 42 tests `datalayer`, 55 tests
`reputation`; `commitment.rs` de ambas copias.

## DEC-8 · 2026-12-09 · Cota `changedEntries` en `AVIPMessageCodec.sol`: sin fusionar

**Decide:** Ilich Blanco.

**Motivo:** la cota protege un transporte que aún no está desplegado; el registry
desplegado ya aplica la misma cota en la ruta directa
(`AVIPRegistry.sol:349-353`). Fusionar añadiría superficie de contrato justo antes de
decidir la línea base de auditoría.

**Clase:** C. `AVIPMessageCodec.sol` cambia bytecode de sus importadores; no es
free-lane. **Alternativa descartada:** fusionar y declarar el desfase con Fuji.

**Evidencia:** `docs/audit/p12-mutation-2026-12-09.md`;
`integrations/avalanche/contracts/AVIPMessageCodec.sol`;
`integrations/avalanche/test/M7dTransport.t.sol`.

**Reabrir cuando:** se decida `DEC-9`.

## DEC-9 · Línea base de auditoría — abierta

**Estado:** abierta; no decidida.

**Opciones:**

1. Auditar la base actual, declarando como fuera de alcance `P-12(b)`, `P-12(c2)`,
   el compromiso de eventos, el bond del sequencer, `B-4` y la rotación del guardián.
2. Esperar a `T1-M1`/`T1-M2`.

**Evidencia:** `docs/audit/open-items.md`; `docs/grants/team1-reserved-work.md`;
`docs/design/p18-bounty-note.md`.

## DEC-10 · Ruta de P-18 — abierta

**Estado:** abierta; no decidida.

**Opciones:**

1. Bond del sequencer + pool con topes.
2. Alcance reducido: sequencer confiable + atestación + re-ejecución pública
   off-chain; consecuencia ligada a `B-4`.
3. Posponer hasta definir el compromiso de eventos y medir `f_c` on-chain.

**Dependencia:** el compromiso de eventos no existe on-chain; la Ruta 1 no puede
implementarse antes de definirlo. `B-4` sigue abierto para la Ruta 2.

**Evidencia:** `docs/design/p18-bounty-note.md`;
`integrations/avalanche/contracts/AVIPRegistry.sol:98-105`, `:349-353`;
`docs/paper/main.tex:999`, `:1009`, `:1011`, `:1380`, `:1384`, `:1396`.

## DEC-11 · 2026-12-17 · X1: índice de digests del archivo privado — adoptado

**Decide:** Ilich Blanco.

**Motivo:** conservar la trazabilidad del archivo privado de sesiones sin
devolver su contenido al repo público. El índice es un manifiesto de 21
archivos (122,604 bytes; raíz `c5afcae5f9270545edc3286eca7c1448c9ac9df0fa14f5c5e98a1c84b6c7e034`)
con `path`, `sha256` y `bytes`; no contiene el texto de las sesiones.

**Alternativa descartada:** waiver explícito (`WAIVED`) sin inventario, porque
no deja nada que un tercero pueda contrastar; reintroducir las sesiones en el
repo, porque expone metodología de agentes que debe permanecer privada.

**Límite declarado:** el gate puede validar la forma del índice, no el contenido
del archivo privado; debe imprimir «índice solamente; contenido no verificable».
Al crear una sesión nueva se añade una fila al CSV, se recalcula la raíz del
manifiesto y se registra en el siguiente lote de anclaje.

**Evidencia:** `docs/audit/sessions-digest-index.csv`;
`docs/audit/sessions-digest-index.md`; `tools/provenance_check.py`.
**Clase:** A (documento no sellado; el índice se incorpora al ancla en el lote
final de P5).

## DEC-12 · 2026-12-17 · X3: `Conclusion` y estado post-sello — adoptado

**Decide:** Ilich Blanco.

**Motivo:** F-020, F-021 y F-022 ya usan `Conclusion`; exigir `resolution`
forzaba a editar retroactivamente un F-log sellado. El estado real es
`F-020 = open` (C-23), `F-021 = resolved` y `F-022 = partial` (`N_b` y
Teleporter abiertos). Se acepta `Conclusion` como campo terminal y el estado
se registra en `docs/audit/flog-status.csv`, anotación posterior al sello.

**Alternativa descartada:** añadir `Resolution` a las entradas del F-log; se
rechaza porque reescribe un registro de falsación sellado y convierte un estado
abierto en un cierre aparente.

**Límite declarado:** el F-log no se edita; `flog-status.csv` es la anotación
posterior y el comprobador debe aceptar `open|partial|resolved`.

**Evidencia:** `docs/audit/numerical-verification.md` (F-020..F-022);
`docs/audit/flog-status.csv`; `docs/audit/flog-historical-evidence.csv`;
cambio de `x3_flog_fields` en `diamond-protocol/tools/dgate.py`.
**Clase:** A (documento no sellado y cambio de comprobador privado/publicado).

## DEC-13 · 2026-12-22 · T2 closeout: inclusión para admisión por entrada — propuesta, pendiente de confirmación

**Propone:** agente. **Decide:** Ilich Blanco. **Estado:** abierto/pendiente de confirmación explícita del owner (no se registra como confirmado por el agente).

**Propuesta:** no usar ZK para admisión por entrada; usar inclusión (Opción A) para prototipo; mantener M4d como camino entregado de v0.3.1; P-12 por Merkle diff y P-21 como regla separada. El argumento principal es el coste no-gas (ceremonia/auditoría/mantenimiento); el gas es secundario; el paper no se cambia. Ver `docs/research/T2-closeout.md`.

**Alternativa descartada:** seguir con Groth16/M4d como mecanismo de admisión sin propiedad demostrada que lo justifique (privacidad/recursión no construidas).

**Condiciones de reapertura:** (a) comprador/uso exige privacidad o propiedad no cubierta por inclusión; (b) prototipo recursivo medido (gas + proving + ceremonia/auditoría) baja de inclusión en el lote objetivo; (c) P-12/P-21 no resolubles con diff/edad; (d) v0.3.2 cambia mecanismo/dominio. Se registra nueva DEC si se reabre.

**Límite declarado:** el hallazgo económico (U_Diamond − U_PoS ≤ −0.01 sin restricción de capital) deja el valor solo para barrera dura de capital 60–100 % o PoS puro no disponible; el modelo no representa esa restricción.

**Evidencia:** `docs/research/T2-closeout.md`; `docs/research/zk-economics.md`; `docs/research/option-a-full.md`; `docs/research/p12-merkle-diff.md`; `docs/research/p21-age-rule.md`.
**Clase:** A (decisión abierta; documento no sellado).
