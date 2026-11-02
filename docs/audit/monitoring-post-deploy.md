# Monitorización post-despliegue — especificación, no infraestructura

Fecha: 2026-11-02. Implementa `R6-38` (rec. #15 del informe de 2026-11-02).
Rama `research/audit-r6-2026-11-02`, base `8020fde`.

**Estado: no implementado.** Este documento define qué se vigila, con qué señal,
con qué umbral y qué se hace cuando salta. No hay ningún dashboard, alerta ni
indexer desplegado, y no se presenta como si lo hubiera: el despliegue existente
es Fuji (chain 43113, fase 1, `verifier = address(0)`, ver
`docs/architecture/implementation-plan.md:191`) y no tiene operación 24/7 detrás.

Lo que sí es cierto hoy, y es la razón de que esto se pueda escribir: **cada
condición de abajo se puede observar desde un evento o un `view` que ya existe**
en los contratos. No hace falta instrumentar el código; hace falta escucharlo.

## 1. Qué emite cada contrato (la superficie observable)

| Contrato | Señal | Dónde |
|---|---|---|
| `AVIPRegistry` | `CommitmentPosted(epoch, root, …)` | `interfaces/IAVIPRegistry.sol:57` |
| `AVIPRegistry` | `SequencerProposed(next, eta)`, `SequencerChanged(prev, next)`, `SequencerChangeCancelled(dropped)` | `IAVIPRegistry.sol:72,75,78` |
| `AVIPRegistry` | `VerifierProposed(next, eta)`, `VerifierChanged(prev, next)`, `VerifierChangeCancelled(dropped)` | `IAVIPRegistry.sol:83,86,89` |
| `AVIPRegistry` | `commitmentOf(uint256 epoch)`, `CHANGE_DELAY = 2 days` | `AVIPRegistry.sol:373`, `:134` |
| `AVIPCommitmentRelay` | `CommitmentAnnounced`, `CommitmentPropagated` | `AVIPCommitmentRelay.sol:82,91` |
| `AVIPMessageEndpoint` | `nextNonce(bytes32 destination)`; reverts `MessageAlreadyDelivered` / `UnauthorizedOrigin` / `NotTeleporter` | `AVIPMessageEndpoint.sol:239`, `:105,108,99` |
| `AVIPCollusionAlertChannel` | `AlertRaised(epoch, graphDigest, rightAlert, …)`, `AlertFlagged(source, epoch, graphDigest)` | `AVIPCollusionAlertChannel.sol:77,86` |
| `AVIPSlashingChannel` | `SlashingNotified(validator, epoch, ingestionDigest, …)`, `SlashingExecuted(…)` | `AVIPSlashingChannel.sol:61,75` |
| `AVIPStakeVault` | `Deposited`, `Withdrawn`, `StakeDebited`, `FeePaid`, `ManagerBound` | `AVIPStakeVault.sol:160,165,173,180,184` |
| `AVIPBurnSink` | `FundsBurned(amount, reason, totalBurned)` | `AVIPBurnSink.sol:48` |
| `Groth16Verifier` | `VerifyingKeyInstalled(digest, numPublicInputs)`, `verifyingKeyDigest()` | `verifiers/Groth16Verifier.sol:73` |


## 2. Alertas on-chain

Severidad: **P1** = parar y mirar ya; **P2** = mirar hoy; **P3** = registrar.
Todas se calculan desde el log de eventos; ninguna requiere privilegios.

| # | Señal | Disparo | Sev | Qué significa | Acción |
|---|---|---|---|---|---|
| A1 | `SequencerProposed` | cualquier emisión | **P1** | alguien con `guardian` quiere cambiar el secuenciador | confirmar que es el guardian esperado; si no, es incidente, no alerta |
| A2 | `SequencerChanged` | emisión **antes** de `eta = propuesta + CHANGE_DELAY` | **P1** | el retraso de 2 días no se respetó, o el reloj del monitor miente | comparar `eta` con el timestamp del bloque; si el contrato lo permitió, es un defecto |
| A3 | `CommitmentPosted` | hueco de epochs > 2 sobre la cadencia nominal | **P2** | el secuenciador no publica: la capa de datos está parada | mirar el secuenciador off-chain; sin epoch nuevo, `UnknownEpoch` bloquea el resto |
| A4 | `CommitmentPosted` | `epoch` no monótono o repetido | **P1** | replay o bug de secuenciador | congelar el secuenciador; el contrato debería haber revertido |
| A5 | `CommitmentPosted` | `sourceChainId`/`formulaDigest` distintos a los del despliegue | **P1** | el secuenciador apunta a otro origen o a otra fórmula (M-15) | no es ruido: es la comprobación de consistencia que añadió el audit interno |
| A6 | `VerifierProposed` / `VerifierChanged` | cualquier emisión | **P1** | cambia el verificador: cambia qué pruebas se aceptan | exigir la ceremonia y el digest nuevo (`verifyingKeyDigest()`) antes de aceptar |
| A7 | `verifyingKeyDigest()` | distinto del anotado en el despliegue | **P1** | el verificador instalado no es el que se cree | parar la admisión; es la comprobación que hace barata la rotación |
| A8 | `CommitmentAnnounced` sin `CommitmentPropagated` | > 2 epochs de retraso | **P2** | el relay no propaga: las subnets no ven el compromiso | mirar el relayer y el estado de Teleporter |
| A9 | `AlertFlagged` | cualquier emisión | **P2** | hay una alerta de colusión registrada (y no se puede borrar: sólo crece) | abrir el caso; `graphDigest` es la evidencia |
| A10 | `SlashingNotified` sin `SlashingExecuted` | > 1 epoch | **P2** | notificación entregada pero no ejecutada | revisar la ejecución del manager y el `Safe` como `slashAuthority` |
| A11 | `StakeDebited` con importe > stake del validador | cualquier emisión | **P1** | contabilidad rota | parar débitos; el vault debería haber revertido con `InsufficientEscrow` |
| A12 | `FundsBurned` | `amount` que no cuadra con el `StakeDebited` del mismo epoch | **P1** | el destino del slashing no es el sink | revisar la conexión manager → sink |
| A13 | `nextNonce(dest)` | no avanza tras un `send` exitoso | **P2** | mensajes que no salen, o `MessageAlreadyDelivered` en destino | mirar el endpoint destino: es at-most-once, no un reintento |
| A14 | reverts `UnauthorizedOrigin`/`NotTeleporter` en simulación | repetidos | **P2** | alguien intenta hablar por el canal con un origen no permitido | registrar y vigilar la frecuencia; es un intento, no un fallo |

## 3. Alertas off-chain (lo que no está en la cadena)

| # | Señal | Disparo | Sev |
|---|---|---|---|
| B1 | Epoch publicado con retraso > 2× la cadencia | el secuenciador no arranca o no tiene RPC | P2 |
| B2 | Prueba ZK generada con un `verifyingKeyDigest` que no es el on-chain | desajuste prover/verificador | P1 |
| B3 | Cola del relayer creciendo > 100 mensajes | Teleporter degradado | P2 |
| B4 | El prover tarda > 2× la mediana de `src/zk/scripts/m7c_output.txt` | regresión de rendimiento o máquina dimensionada corta | P3 |
| B5 | Discrepancia entre el root local del tensor y `commitmentOf(epoch)` | el secuenciador publicó otro árbol | P1 |

## 4. Lo que la monitorización **no** puede arreglar

Esto va aquí y no en un pie de página, porque una alerta sin palanca es teatro:

- **No hay pausa.** `grep -ci 'pausable|function pause' integrations/avalanche/contracts/*.sol`
  da 0 en los nueve contratos. Ante un P1 la palanca es **humana**: dejar de
  publicar epochs y no firmar. Un `pause` es `T1-M1` («guardian rotation,
  pause»), no este documento.
- **El `guardian` es inmutable** (`AVIPRegistry.sol:126`): si se compromete la
  clave no hay rotación on-chain. Es `R6-16` (rec. #3 del informe).
- **El vault no tiene owner, ni pausa, ni upgrade path** — es explícito en
  `implementation-plan.md:2392-2396` («no owner, pause, upgrade path or setter …
  the whole mutable surface»). No se puede arreglar un saldo desde fuera; sólo
  se puede detener la operación.

Una monitorización honesta dice esto en la primera pantalla del runbook, no en
la última.

## 5. Infraestructura mínima propuesta

No hace falta una plataforma: hace falta un proceso que no se caiga.

1. **Indexer** (uno): `eth_getLogs` sobre los tres contratos con estado
   (`AVIPRegistry`, `AVIPCommitmentRelay`, `AVIPStakeVault`) cada bloque, con
   `fromBlock` persistido. Es un bucle, no un framework.
2. **Reglas**: las tablas §2/§3, evaluadas en el mismo proceso. Un fichero de
   configuración, no código.
3. **Salida**: webhook (Telegram/Slack) para P1/P2 y un fichero append-only para
   todo. El fichero es lo que se enseña en una auditoría; el webhook sólo
   despierta.
4. **Prueba del propio monitor**: en Fuji, provocar `SequencerProposed` desde el
   `guardian` de testnet y comprobar que A1 salta en < 1 bloque. Un monitor sin
   esa prueba es una hipótesis.
5. **Retención**: 90 días de logs on-chain (barato) y las 38 salidas selladas
   como referencia para calibrar B4.

## 6. Qué falta para que esto deje de ser una especificación

| Paso | Depende de | Estado |
|---|---|---|
| indexer + reglas + webhook | nadie (carril libre) | **no hecho** |
| prueba de A1 en Fuji | `FUJI_RPC_URL` y la clave del `guardian` de testnet | **no hecho** |
| alerta de pausa real | `T1-M1` (guardian rotation, pause) | bloqueado por diseño |
| alerta de ceremonia / verificador definitivo | `G3` (dormido) | bloqueado por diseño |

Mientras esas dos últimas estén bloqueadas, A1/A6/A7 son las que sostienen el
sistema: son las únicas que avisan de un cambio de poder sin que exista un
mecanismo que lo impida.
