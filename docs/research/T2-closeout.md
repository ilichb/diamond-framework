# T2 — closeout: the ZK-vs-inclusion question for per-entry admission

**Status:** **decision proposal** by the agent (2026-12-22); **owner of the decision: Ilich Blanco**, recorded as **DEC-13 (pending explicit owner confirmation)** in [`docs/decisions/decision-log.md`](../decisions/decision-log.md). It does **not** change the paper, contracts, tag, DOI or anchor. M4d remains the delivered admission path; Option A (inclusion) remains selected for prototyping, not adopted.
**Related:** [T2 cost model](zk-economics.md) · [Option A decision](option-a-decision.md) · [T2g full flow](option-a-full.md) · [T2c batch](batch-verification.md) · [T2d recursion](recursion-feasibility.md) · [T2e privacy](privacy-circuit.md) · [P-12 diff](p12-merkle-diff.md) · [P-21 age](p21-age-rule.md) · [D-7 spec](../architecture/d7-root-leaf-spec.md)

## 0. Decision record (for DEC-13)

- **Propuesta:** agente, 2026-12-22.
- **Quién decide:** Ilich Blanco. **Estado:** pendiente de confirmación explícita; este documento no la sustituye.
- **Decisión propuesta:** no usar ZK para admisión por entrada en el próximo incremento; usar inclusión (Opción A) para prototipo; mantener M4d como camino entregado de v0.3.1; P-12 por Merkle diff y P-21 como regla separada.
- **Condiciones de reapertura (obligatorias):** (a) un comprador/uso exige privacidad o una propiedad que la inclusión no puede dar; (b) un prototipo recursivo **medido** (gas + proving + ceremonia/auditoría) baja de la inclusión en el tamaño de lote objetivo; (c) P-12/P-21 no se pueden resolver con diff/edad y requieren ZK; (d) el paper v0.3.2 cambia el mecanismo o el dominio. Si se reabre, se registra nueva DEC.

## 1. Por qué cerrar (orden correcto)

**Primero, el coste no-gas — es el argumento que decide:**
- M4d exige **ceremonia/trusted setup**, **auditoría del circuito y de la clave**, mantenimiento de la clave/verificador y una superficie de confianza adicional (R1CS candidato, ceremonia inexistente, quórum de desarrollo). La inclusión no exige nada de eso.
- Recursión y privacidad no están construidas; construirían más ceremonia/auditoría y, en el caso de P-12, Keccak in-circuit es inviable a este tamaño.
- La inclusión ya está en el camino de fraude/datos; mantener un segundo árbol Poseidón y un puente añade deuda de sincronización (D-7).

**Segundo, no hay una propiedad demostrada que justifique el premium:** con validador y norma públicos, M4d no oculta; la agregación/recursión no está medida; la privacidad de `norm` (+834 constraints) rompe `S_f(T)`.

**Tercero, el gas — argumento secundario, no el principal:** verificación 20.32× fría; escenario 3.80×; T2g 2.84×/2.61× medidas; batch ~9× inclusión; el ahorro absoluto (~256–291k gas/admisión) es probablemente céntimos por admisión a gas prices típicos, aunque depende de la L1 y no se asumió fiat.

## 2. Qué se propone

1. **Admisión por entrada:** inclusión (Opción A) para prototipo; **M4d permanece entregado** en v0.3.1; no se adopta A ni se retira M4d sin D-7/migración/auditoría.
2. **P-12:** binding por **Merkle diff** (paths y frontier compacto); el registro deriva `changedEntries`; no requiere ZK para el conteo. Transición frontier 1/3/10/50 = 208k/242k/390k/1.44M gas (prototipo, `viaIR`, calldata excluida); unlisted/51/old-root/non-sequencer rechazados; 23 tests P-12.
3. **P-21:** regla de edad + gate de admisión en manager/vault (142,874 gas, 3/3 tests); **no cerrada**: cambiar a otro valor falso refresca, un admitido no se expulsa, política de `A`/renovación/salida abierta.
4. **Recursión/privacidad:** diferidas para admisión; se reabren solo por una propiedad/comprador concreto o condición de reapertura.
5. **Transición de época ZK:** no necesaria para binding de conteo; si se exige transición privada, se reabre la decisión de hash/ceremonia.

## 3. Reconciliación con el paper v0.3.1 (obligatoria en v0.3.2)

El paper depositado presenta **Groth16/M4d como eje** de la admisión. Este cierre **no cambia el paper**; un lector del repo verá que el proyecto considera el ZK injustificado para admisión por entrada. v0.3.2 debe decirlo explícitamente y reencuadrar los activos defendibles:
- la **metodología de verificación** (dgate, F-log, claim registry, ancla/OTS, CI);
- la **formalización del problema de atribución/frescura** (P-12/P-21) y sus prototipos;
- la **reducción de stake para quien tiene una barrera dura de capital** (no para un validador sin restricción; ver §4);
- el circuito/contratos/evidencia como **base reproducible**, no como mecanismo adoptado.

## 4. Hallazgo económico (validado contra el paper, 2026-12-23)

El paper mide IR contra **no participar** (`U ≥ 0`), no contra PoS puro:
`U_Diamond = π_val − ω·S_f*(r) − F0`; `U_PoS = π_val − ω·Θ`; `S_f* = Θ − C_R(r)`; por tanto
`U_Diamond − U_PoS = ω·C_R(r) − F0`.
En el dominio admisible `C_R(r) < 0.4`, `ω ≤ 0.10`: `ω·C_R ≤ 0.04`; con `F0 = 0.05` desplegado (o `0.07667` óptimo admisible), `U_Diamond − U_PoS ≤ −0.01` (peor con el óptimo). **Un validador sin restricción de capital, si PoS puro está disponible con el mismo ingreso, está estrictamente mejor en PoS puro.** El modelo no representa una restricción dura de capital.
**Consecuencia:** el valor solo aparece si PoS puro no está disponible o si el validador tiene una **barrera dura de capital** (puede aportar entre el 60 % y el 100 % del stake, no más). No ofrecer “capital más barato” como propuesta general; preguntar en entrevistas cuántos validadores están bloqueados por esa barrera. Si la respuesta es “ninguno”, H1/H2 fallan por ese canal.
**Supuestos que refutarían el hallazgo:** pure PoS no disponible al mismo ingreso; beneficios no modelados de Diamond (reputación/underwriting/identidad) que el paper no cuantifica; `ω > 0.125` o `F0` menor que `ω·C_R` (fuera del dominio/support actual). El paper debe declararlo en v0.3.2.

## 5. Evidencia

- T2: [zk-economics.md](zk-economics.md), [experiment](experiments/zk_vs_inclusion.py); T2g: [option-a-full.md](option-a-full.md); T2c/T2d/T2e: [batch](batch-verification.md), [recursion](recursion-feasibility.md), [privacy](privacy-circuit.md).
- P-12: [p12-merkle-diff.md](p12-merkle-diff.md); P-21: [p21-age-rule.md](p21-age-rule.md); D-7: [d7-root-leaf-spec.md](../architecture/d7-root-leaf-spec.md).

## 6. Open (no es parte de este cierre)

- ACP-99 integration (repo no implementa ACP-99; paper lo dice); descubrimiento de comprador antes de construir.
- D-7 migration; P-12 integration/compaction/audit; P-21 policy (admitidos, renovación/salida, liveness); audit.
- Identity/Sybil, attribution, collusion sanctions, calibration; v0.3.2 paper/metadata.

## Non-claims

- Es una **propuesta** (DEC-13 pendiente de Ilich), no una decisión confirmada ni un claim del paper; no cambia contratos/tag/DOI/ancla.
- No declara A adoptada/auditada/producción; no declara P-12/P-21 cerrados; no declara ZK inútil (no justificado para admisión por entrada en la evidencia actual).
