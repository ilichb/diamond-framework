# Trazabilidad de contratos — milestones, plan y auditoría fuera del código

**Para:** revisión de contratos (Blas / Avalanche Latam) y mantenimiento.
**Estado:** propuesta de organización; **no** cambia contratos, ABI, bytecode ni el ancla. Es un mapa para mover la narrativa histórica fuera del código sin perder trazabilidad.
**Fecha:** 2026-12-22
**Relacionado:** [referencia de parámetros](parameters.md) · [plan de implementación](implementation-plan.md) · [open-items](../audit/open-items.md) · [claim registry](../audit/claim-registry.csv)

## 1. Diagnóstico

Blas tiene razón: los contratos mezclan **comportamiento actual** (fórmulas, unidades, invariantes, roles) con **historia del proyecto** (`M1`–`M9c`, `§5.2`, `§12.1.2`, `P-01`, `R5-1`, `C-20`, `D-7`). Esa mezcla hace más lenta la lectura y obliga a abrir el plan para entender una línea de código.

Inventario reproducible (script [`annotation_inventory.py`](annotation_inventory.py); salida [`annotation_inventory.txt`](annotation_inventory.txt)):

- **167 líneas** de 4,021 líneas de Solidity (`integrations/avalanche/contracts/**`, incluidas interfaces y verificadores) contienen al menos una referencia de este tipo.
- Concentración: `AVIPRegistry.sol` (30), `AVIPMessageCodec.sol` (25), `AVIPValidatorManager.sol` (21), `IAVIPValidatorManager.sol` (14), `AVIPCommitmentRelay.sol` (11), `IAVIPRegistry.sol` (10), `AVIPSlashingChannel.sol` (10), `AVIPCollusionAlertChannel.sol` (9), `AVIPStakeVault.sol` (7).
- La mayor parte son `M*` y `§*`; el resto son IDs de auditoría (`P-*`, `R5-*`, `C-*`, `D-7`). No todos se eliminan: la mayoría de las líneas también llevan contenido útil (p. ej. por qué un check impide un ataque). El objetivo es **mover la historia**, no borrar el porqué.

## 2. Política propuesta

**Se queda en el código** (comentario de contrato/función):
- qué hace la función, unidades, fórmulas y redondeo;
- precondiciones, postcondiciones, errores y efectos externos (p. ej. custody/debit);
- invariantes de seguridad y por qué un check está ahí (p. ej. `isAdmitted => stakeOf >= requiredStake`);
- estado/roles y sus restricciones actuales;
- como mucho, una referencia corta a este documento si aporta contexto.

**Se va a este documento** (o a `docs/audit/`/plan):
- identificadores históricos `M1`–`M9c`, `§x.y`, `P-*`, `R5-*`, `F-*`, `C-*`, `D-*`;
- “originalmente”, “antes de”, “desde M9b”, “el plan lo llamaba…”;
- qué test o auditoría cerró un hallazgo y cuándo;
- decisiones de diseño que ya no se ven en el código actual.

**No se toca** sin revisión: ABI, cuerpos de función, errores, eventos, constantes y tests; un cambio de solo comentarios debe demostrar **mismo bytecode** y suite verde. Los comentarios no están sellados por el ancla (`integrations/` queda fuera), pero **sí** hay citas de línea en `docs/audit/` y en el paper; mover líneas puede romper referencias. Por eso la limpieza va después de este mapa y con un diff revisable, no en el mismo commit que la documentación.

## 3. Mapa rápido: de qué habla cada referencia

| Referencia | Qué designa | Contratos/funciones principales | Dónde seguir leyendo |
|---|---|---|---|
| `M1` | Compromiso de época / inclusión Merkle | `AVIPRegistry` (`commitmentOf`, `verifyEntry`, `postCommitment`) | `implementation-plan.md` M1; `src/datalayer/src/commitment.rs`; `AVIPRegistry.t.sol`, `DatalayerInclusion.t.sol` |
| `M2` | Admisión y regla de stake | `AVIPValidatorManager` (`admit`, `requiredStakeFor`, `collateralFor`, `slash`) | plan §5.2; `AVIPValidatorManager.t.sol` |
| `M3` | Verificador BN254/Groth16 | `Bn254`, `Groth16Verifier` | plan §5.2.2; `Bn254.t.sol`, `Groth16Verifier.t.sol` |
| `M4a`/`M4b`/`M4d` | Prover/circuitos; M4d es el instalado (4,827 constraints, 4 inputs) | `src/zk` (`admission.rs`, `m4d_fixture.rs`) | plan §5.5; `M4dRealKey.t.sol`; paper |
| `M5` | RMT/colusión y umbrales `q99` | `src/rmt`; `AVIPMessageCodec` (payload de alerta), `AVIPCollusionAlertChannel` | plan M5; tests M5; `q99` |
| `M6` | Pesos de reputación/votación — **deferido** | Sin contrato; solo comentarios | plan M6 |
| `M7`/`M7b`/`M7c`/`M7d` | Data layer/mensajería/transporte | `AVIPMessageCodec`, `AVIPMessageEndpoint`, `AVIPCommitmentRelay`, `AVIPSlashingChannel`, `AVIPCollusionAlertChannel`; `bridge.rs` | plan §5.4; tests `M7b`/`M7cBridge`/`M7dTransport` |
| `M8` | Custodia y contabilidad del vault | `AVIPStakeVault` (`deposit`, `withdraw`, `debit`, `payFee`, `bindManager`) | plan §5.12; `M8StakeVault.t.sol`; `test/invariant/AVIPInvariants.t.sol` |
| `M9a` | Par de autoridades y rotaciones del registro | `AVIPRegistry` (guardian/sequencer/verifier, `CHANGE_DELAY`) | plan §12.1.2; `AVIPRegistry.t.sol` |
| `M9b` | Slash del récord completo | `AVIPValidatorManager.slash` | plan §12.1.2; tests de slash/eyección |
| `M9c` | Recargo por eyección `κ` | `AVIPValidatorManager.admit`/`slash`; `_ejections` | plan §12.1.2; `test_ejection_*` |
| `§5.2` | Admisión, registro y dominio admisible | `AVIPValidatorManager`, `AVIPRegistry` | plan §5.2 |
| `§5.12` | Custodia/vault | `AVIPStakeVault` | plan §5.12 |
| `§12.1.2` | Batch contractual M9 | manager/registro | plan §12.1.2 |
| `§4` | Mensajería/transporte | codec/endpoint/relays | plan §4; `avalanche-integration.md` |
| `§6.4` | Payment rule (paper) | manager/vault | paper §6.4 |
| `P-01`, `P-03`, `P-04`, `P-08`, `P-10`, `P-13`, `P-16`, `P-33` | Hallazgos de auditoría y remediaciones | manager/registro/verificador | `docs/audit/open-items.md`; claim registry; tests |
| `R5-1`, `R5-2` | Convención del árbol keccak (fondo; promoción de impar) | `AVIPRegistry.verifyEntry`; data layer | `open-items.md`; `DatalayerInclusion.t.sol` |
| `C-20` | Benchmark de gas de precompiles | `benchmarks/`; paper §9 | claim registry; `benchmarks/README.md` |
| `D-7` | `T → W` (posición ↔ dirección) y puente Poseidón/keccak | `bridge.rs`; paper §10; T2b/T2g | paper §10; `src/zk/src/bridge.rs`; `docs/research/` |
| `F-*` | Falsification log | Cualquiera | `docs/audit/falsification-log.md` |
| `C-*` | Claims registrados | Cualquiera | `docs/audit/claim-registry.csv` |

> Las referencias `P-196`/`P-197` que aparecen en comentarios de `Bn254` son **EIP-196/EIP-197**, no hallazgos; no están en el inventario por el filtro de palabra completa.

## 4. Ejemplo de qué mover y qué dejar

`AVIPValidatorManager` abre hoy con ~45 líneas que mezclan la regla económica actual, la historia M2/M9c y la división de responsabilidades. Un lector nuevo necesita saber **qué hace hoy**:

- **Dejar** (contenido actual): `CoA = S_f + C_R >= Theta`; `S_f* = max(S_min, Theta - C_R(r))`; `C_R(r)=0.8r/(1+r)`; `Theta` congelado; el manager comprueba `Theta_r`, stake y anti-replay; custodia y `debit`; el recargo `κ` en la re-admisión; handshake con el vault.
- **Mover** (historia): “M2 de `docs/architecture/implementation-plan.md` (§5.2)”; “M9c”; “M8”; “deferred M6”; “M7”; “P-03”; “§12.1.2”; “the old circuit…”.
- **Resultado esperado:** cabecera de 10–15 líneas con la regla y las invariantes; la historia y los IDs en este documento, enlazados desde el README/plan.

## 5. Plan de limpieza (revisable, no ejecutado)

1. **Este commit:** docs + inventario + escenarios; sin tocar contratos.
2. **Siguiente PR (comentarios):** limpiar `AVIPValidatorManager.sol`, `AVIPStakeVault.sol`, `AVIPRegistry.sol` y las interfaces de manager/registro; sustituir historia por comportamiento actual y, como mucho, enlace a este documento.
3. **Verificación del PR:** `forge build` + comparar bytecode/ABI antes/después (debe ser idéntico), `forge test` completo, revisar citas de línea en `docs/audit` y en el paper; `dgate check`. No re-ancla porque `integrations/` está fuera del sello, pero se declara.
4. **Resto:** `AVIPMessageCodec`, relays, canales y `Bn254`/verificador en un segundo PR; `docs/audit` no se reescribe, se enlaza.
5. **Blas:** revisar el mapa y decir qué comentarios le sobran/confunden; el objetivo es que el código se lea sin abrir el plan.

## 6. Lo que este cambio no hace

- No cambia comportamiento, ABI, gas ni tests.
- No modifica el ancla, el tag, el DOI ni el paper.
- No borra historia de auditoría: la mueve a un lugar enlazado.
- No convierte los milestones en “letra pequeña”: el mapa conserva la trazabilidad completa.
