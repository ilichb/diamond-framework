# Análisis estático informativo — Slither

Fecha: 2026-11-02. Rama `research/audit-r6-2026-11-02` (base `8020fde`, la punta de
`wip/v0.2.3`). Implementa `R6-37` (rec. #14 del informe de 2026-11-02) como
**señal, no como veredicto**: este documento reúne la salida cruda de las
herramientas y **no clasifica nada**. Ningún hallazgo de aquí es todavía un
defecto, ni un falso positivo: eso lo decide el owner leyendo la lista, y hasta
que lo decida `docs/audit/open-items.md` no gana filas por estas herramientas.

El workflow que lo produce es `.github/workflows/ci-static.yml`, y es un fichero
**nuevo**: `audit-gate.yml` (par 7 del ancla) no se toca, y el job lleva
`continue-on-error` porque un analizador que bloquea la rama se desactiva en una
semana.

**Aderyn fue retirado por Cyfrin** (su instalador oficial declara que ya no se
mantiene y las descargas fueron retiradas). El job se eliminó el 2026-12-10.
Las entradas históricas de Aderyn se conservan en §3 y en las tablas de §2;
no son herramientas activas.

## 1. Herramientas, versiones y ejecución

| Herramienta | Versión | Cómo se fijó | Estado local |
|---|---|---|---|
| Slither | 0.11.6 | `slither-analyzer==0.11.6` (pip) | ejecutado, 53 hallazgos |
| solc | 0.8.33 | el del repo (`foundry.toml`) vía `solc-select` | usado por Slither |
| Aderyn | 0.3.4 | tarball histórico `aderyn-linux-amd64.tar.gz`, sha256 `5b8cd906d294770d0cfe48f3ff23bebd776555ac65abeb63b35df9de49de982d` | **retirado por Cyfrin (2026-12-10); solo histórico (§3)** |

Comandos exactos (desde `integrations/avalanche/`, con `out/` ya construido):

```bash
forge build
slither . --filter-paths 'test|scripts|benchmarks' --json slither-report.json \
   2>&1 | tee slither-report.txt
```

**Sobre el código de salida, medido, no supuesto:** Slither 0.11.6 sale con 255
y el JSON sigue siendo válido (`success: true`, `error: null`, 0 tracebacks). No
es un fallo: `slither/utils/command_line.py:59` trae `"fail_on": FailOnLevel.PEDANTIC`
por defecto, así que **cualquier** hallazgo hace `sys.exit(-1)` (`__main__.py:1049`).
Por eso el workflow no usa el exit code como señal binaria y publica el informe
como artefacto.

Cobertura del análisis: 20 contratos, 102 detectores. `--filter-paths` deja
fuera `test/`, `scripts/` y `benchmarks/`.

## 2. Slither: 53 hallazgos, ninguno clasificado

Reparto por impacto: High 2, Medium 6, Low 19, Informational 23, Optimization 3. Por confianza: High 28, Medium 25.

### 2.1 Recuento por detector

| Detector | Impacto máx. | Nº |
|---|---|---|
| `naming-convention` | Informational | 14 |
| `reentrancy-events` | Low | 7 |
| `uninitialized-local` | Medium | 4 |
| `assembly` | Informational | 4 |
| `calls-loop` | Low | 3 |
| `reentrancy-benign` | Low | 3 |
| `unimplemented-functions` | Informational | 3 |
| `immutable-states` | Optimization | 3 |
| `reentrancy-balance` | High | 2 |
| `shadowing-local` | Low | 2 |
| `missing-zero-check` | Low | 2 |
| `timestamp` | Low | 2 |
| `low-level-calls` | Informational | 2 |
| `reentrancy-no-eth` | Medium | 1 |
| `unused-return` | Medium | 1 |

### 2.2 Los ocho hallazgos de impacto Medium o High, literal

Transcritos con el texto de Slither y su localización; la columna «qué dice» es la
primera línea de la descripción de la herramienta, sin interpretarla.

| # | Detector | Impacto/Confianza | Localización | Qué dice (literal) |
|---|---|---|---|---|
| 1 | `reentrancy-balance` | High / Medium | `contracts/AVIPStakeVault.sol:435` | Reentrancy in AVIPStakeVault._transferOut(address,uint256) (contracts/AVIPStakeVault.sol#435-440): |
| 2 | `reentrancy-balance` | High / Medium | `contracts/AVIPStakeVault.sol:424` | Reentrancy in AVIPStakeVault._pullTo(address,address,uint256) (contracts/AVIPStakeVault.sol#424-432): |
| 3 | `reentrancy-no-eth` | Medium / Medium | `contracts/AVIPMessageEndpoint.sol:314` | Reentrancy in AVIPMessageEndpoint._send(uint8,bytes) (contracts/AVIPMessageEndpoint.sol#314-333): |
| 4 | `uninitialized-local` | Medium / Medium | `contracts/verifiers/Groth16Verifier.sol:189` | Groth16Verifier._wellFormed(Groth16Verifier.VerifyingKey).n (contracts/verifiers/Groth16Verifier.sol#189) is a local variable never initialized |
| 5 | `uninitialized-local` | Medium / Medium | `contracts/verifiers/Groth16Verifier.sol:188` | Groth16Verifier._wellFormed(Groth16Verifier.VerifyingKey).pairs (contracts/verifiers/Groth16Verifier.sol#188) is a local variable never initialized |
| 6 | `uninitialized-local` | Medium / Medium | `contracts/verifiers/Groth16Verifier.sol:120` | Groth16Verifier.verify(uint256[2],uint256[2][2],uint256[2],uint256[]).n (contracts/verifiers/Groth16Verifier.sol#120) is a local variable never initialized |
| 7 | `uninitialized-local` | Medium / Medium | `contracts/verifiers/Groth16Verifier.sol:119` | Groth16Verifier.verify(uint256[2],uint256[2][2],uint256[2],uint256[]).pairs (contracts/verifiers/Groth16Verifier.sol#119) is a local variable never initialized |
| 8 | `unused-return` | Medium / Medium | `contracts/verifiers/Groth16Verifier.sol:206` | Groth16Verifier._accepted(uint256[24],uint256) (contracts/verifiers/Groth16Verifier.sol#206-209) ignores return value by (ok,None) = Bn254.pairingCheck(pairs,n) (contracts/verifiers/Groth16Verifier.sol#207) |

### 2.3 Los 53, en orden de impacto

| # | Detector | Impacto | Confianza | Localización |
|---|---|---|---|---|
| 1 | `reentrancy-balance` | High | Medium | `contracts/AVIPStakeVault.sol:435` |
| 2 | `reentrancy-balance` | High | Medium | `contracts/AVIPStakeVault.sol:424` |
| 3 | `reentrancy-no-eth` | Medium | Medium | `contracts/AVIPMessageEndpoint.sol:314` |
| 4 | `uninitialized-local` | Medium | Medium | `contracts/verifiers/Groth16Verifier.sol:189` |
| 5 | `uninitialized-local` | Medium | Medium | `contracts/verifiers/Groth16Verifier.sol:188` |
| 6 | `uninitialized-local` | Medium | Medium | `contracts/verifiers/Groth16Verifier.sol:120` |
| 7 | `uninitialized-local` | Medium | Medium | `contracts/verifiers/Groth16Verifier.sol:119` |
| 8 | `unused-return` | Medium | Medium | `contracts/verifiers/Groth16Verifier.sol:206` |
| 9 | `calls-loop` | Low | Medium | `contracts/AVIPMessageEndpoint.sol:314` |
| 10 | `calls-loop` | Low | Medium | `contracts/AVIPMessageEndpoint.sol:314` |
| 11 | `calls-loop` | Low | Medium | `contracts/AVIPMessageEndpoint.sol:314` |
| 12 | `missing-zero-check` | Low | Medium | `contracts/AVIPSlashingChannel.sol:109` |
| 13 | `missing-zero-check` | Low | Medium | `contracts/AVIPCollusionAlertChannel.sol:118` |
| 14 | `reentrancy-benign` | Low | Medium | `contracts/AVIPBurnSink.sol:67` |
| 15 | `reentrancy-benign` | Low | Medium | `contracts/AVIPStakeVault.sol:403` |
| 16 | `reentrancy-benign` | Low | Medium | `contracts/AVIPStakeVault.sol:331` |
| 17 | `reentrancy-events` | Low | Medium | `contracts/AVIPBurnSink.sol:67` |
| 18 | `reentrancy-events` | Low | Medium | `contracts/AVIPSlashingChannel.sol:129` |
| 19 | `reentrancy-events` | Low | Medium | `contracts/AVIPStakeVault.sol:331` |
| 20 | `reentrancy-events` | Low | Medium | `contracts/AVIPStakeVault.sol:403` |
| 21 | `reentrancy-events` | Low | Medium | `contracts/AVIPSlashingChannel.sol:172` |
| 22 | `reentrancy-events` | Low | Medium | `contracts/AVIPCommitmentRelay.sol:155` |
| 23 | `reentrancy-events` | Low | Medium | `contracts/AVIPCollusionAlertChannel.sol:134` |
| 24 | `shadowing-local` | Low | High | `contracts/interfaces/IAVIPRegistry.sol:208` |
| 25 | `shadowing-local` | Low | High | `contracts/interfaces/IAVIPRegistry.sol:207` |
| 26 | `timestamp` | Low | Medium | `contracts/AVIPRegistry.sol:293` |
| 27 | `timestamp` | Low | Medium | `contracts/AVIPRegistry.sol:243` |
| 28 | `assembly` | Informational | High | `contracts/verifiers/Bn254.sol:117` |
| 29 | `assembly` | Informational | High | `contracts/AVIPStakeVault.sol:445` |
| 30 | `assembly` | Informational | High | `contracts/verifiers/Bn254.sol:172` |
| 31 | `assembly` | Informational | High | `contracts/verifiers/Bn254.sol:97` |
| 32 | `low-level-calls` | Informational | High | `contracts/AVIPStakeVault.sol:445` |
| 33 | `low-level-calls` | Informational | High | `contracts/AVIPBurnSink.sol:67` |
| 34 | `naming-convention` | Informational | High | `contracts/AVIPStakeVault.sol:125` |
| 35 | `naming-convention` | Informational | High | `contracts/AVIPCollusionAlertChannel.sol:99` |
| 36 | `naming-convention` | Informational | High | `contracts/AVIPMessageEndpoint.sol:134` |
| 37 | `naming-convention` | Informational | High | `contracts/interfaces/IAVIPValidatorManager.sol:137` |
| 38 | `naming-convention` | Informational | High | `contracts/AVIPMessageEndpoint.sol:128` |
| 39 | `naming-convention` | Informational | High | `contracts/interfaces/IAVIPValidatorManager.sol:153` |
| 40 | `naming-convention` | Informational | High | `contracts/AVIPCommitmentRelay.sol:106` |
| 41 | `naming-convention` | Informational | High | `contracts/AVIPStakeVault.sol:116` |
| 42 | `naming-convention` | Informational | High | `contracts/AVIPStakeVault.sol:128` |
| 43 | `naming-convention` | Informational | High | `contracts/verifiers/Groth16Verifier.sol:76` |
| 44 | `naming-convention` | Informational | High | `contracts/AVIPSlashingChannel.sol:84` |
| 45 | `naming-convention` | Informational | High | `contracts/AVIPSlashingChannel.sol:81` |
| 46 | `naming-convention` | Informational | High | `contracts/AVIPBurnSink.sol:39` |
| 47 | `naming-convention` | Informational | High | `contracts/AVIPCommitmentRelay.sol:101` |
| 48 | `unimplemented-functions` | Informational | High | `contracts/AVIPCollusionAlertChannel.sol:46` |
| 49 | `unimplemented-functions` | Informational | High | `contracts/AVIPCommitmentRelay.sol:51` |
| 50 | `unimplemented-functions` | Informational | High | `contracts/AVIPSlashingChannel.sol:48` |
| 51 | `immutable-states` | Optimization | High | `contracts/AVIPValidatorManager.sol:124` |
| 52 | `immutable-states` | Optimization | High | `contracts/AVIPValidatorManager.sol:111` |
| 53 | `immutable-states` | Optimization | High | `contracts/AVIPValidatorManager.sol:117` |

## 3. Aderyn: retirado; registro histórico

No hay salida de Aderyn en este documento, y no la hay porque no se ha podido
ejecutar — no se ha rellenado el hueco a mano:

- el binario precompilado `v0.3.4` (`aderyn-linux-amd64`) exige **glibc 2.39** y
  esta máquina tiene **2.35** (`ldd --version`): `./aderyn-linux-amd64 --version`
  falla con `version 'GLIBC_2.39' not found`;
- el crate `aderyn` de crates.io no sirve como sustituto: su última publicación
  es de 2024-08 y no incluye 0.3.4 (`cargo install aderyn --version 0.3.4` →
  `could not find aderyn in registry with version =0.3.4`);
- compilarlo desde el tag (`cargo install --git … --tag v0.3.4`) arrastra los
  submodules de sus pruebas de integración y se abandonó por tiempo de sesión.

Aderyn fue retirado por Cyfrin el 2026-12-10: el instalador oficial declara que
ya no se mantiene y las descargas fueron retiradas. El job `aderyn` se eliminó de
`ci-static.yml`; estas notas y las entradas de las tablas quedan como registro
histórico, no como herramienta activa. Slither sigue siendo el análisis estático
activo.

## 4. Qué pasa ahora

1. El owner lee §2.2 y decide, hallazgo a hallazgo, si es defecto, decisión
   consciente o ruido de la herramienta. **Nada se ha marcado como falso
   positivo**, ni siquiera lo que parece obvio. — *Actualizado el 2026-11-02:*
   los ocho Medium/High ya están medidos y clasificados en §5, con tests y no con
   opinión; la decisión sobre `P-08` llegó el 2026-11-02 (fuera de `T1-M1`,
   aplicado), así que lo que queda abierto es el re-anclaje, no la clasificación.
2. Lo que resulte ser un defecto entra en `open-items.md` como fila propia, con
   su carril (`L0`…`L7`, o el reservado si toca `src/zk`/pausa/rotación).
3. Lo que resulte ser una decisión consciente se documenta **en el contrato**,
   no aquí: este fichero caduca con la siguiente corrida del workflow.
4. El workflow no se vuelve bloqueante hasta que el owner lo diga. Antes de eso,
   `continue-on-error` es la línea que separa «señal» de «ruido con autoridad».

## 5. Triaje de §2.2 (2026-11-02): los ocho, uno a uno

Slice 2 del punto 1 de §4, hecho con tests. Los ocho hallazgos los decide un
fichero nuevo, `integrations/avalanche/test/SlitherTriage.t.sol` (once tests),
con el adversario en `integrations/avalanche/test/mocks/AttackToken.sol`:

```bash
cd integrations/avalanche && forge test --match-path test/SlitherTriage.t.sol -vv
# 11 passed; 0 failed; 0 skipped
```

Ninguno de los contratos acusados es un doble: se despliegan `AVIPStakeVault`,
`AVIPValidatorManager`, `AVIPRegistry`, `AVIPMessageEndpoint` y
`Groth16Verifier` reales, con el *handshake* real (`registry` → `vault` →
`manager` y la instalación de verificador por `M9a`: propone el guardian, pasa
`CHANGE_DELAY`, ejecuta cualquiera). El único doble es el adversario:
`AttackToken`, un ERC-20 de 6 decimales con *hook* configurable que se dispara
**entre la escritura del saldo y el retorno** —la posición que nombra el detector
`reentrancy-balance`, la de ERC-777—, que puede llamar a quien se le diga,
opcionalmente quemar un saldo mientras está dentro, y que cuenta sus propias
llamadas (`hookCalls`, `lastHookOk`). El vault es el acusado, no el doble.

Lo que un test así puede y no puede decir, dicho antes de la tabla: mide **una
ruta concreta** con un token hostil, no la imposibilidad general de reentrar; y
no hay aquí ninguna corrección ni ningún `slither-disable`, porque el triaje
decide y el owner corrige (§4.1).

### 5.1 Veredicto

| # | Detector | Dónde | Veredicto | Tests que lo deciden |
|---|---|---|---|---|
| 1 | `reentrancy-balance` | `AVIPStakeVault._transferOut` | **refutado** como defecto: el asiento se escribe antes de la llamada, así que el `withdraw` interno encuentra estado final y revierte | `transferOut_aReentrantTransferCannotTakeTheEscrowTwice`, `transferOut_aReentrantSlashCannotOpenTheManagersDoor` |
| 2 | `reentrancy-balance` | `AVIPStakeVault._pullTo` | **refutado** como robo / **confirmado** como residual de conservación (5.2) | `pullTo_aReentrantDepositIsCaughtByTheDeltaCheck`, `pullTo_aCompensatingBurnBreaksConservationOnlyForTheToken`, `pullTo_aReentrantFeeChargeCannotBePushedOntoAnybodyElse` |
| 3 | `reentrancy-no-eth` | `AVIPMessageEndpoint._send` | **refutado**: el nonce se consume antes de la llamada y el frame que revierte lo devuelve | `send_aReentrantSendGetsAFreshNonceInsteadOfARepeatedOne`, `send_aMessengerThatRevertsRollsTheNonceBack` |
| 4-5 | `uninitialized-local` | `Groth16Verifier._wellFormed` (`pairs`, `n`) | **refutado**: el acumulador arranca vacío y se vacía por lote; ninguna entrada de `ic` se salta | `wellFormed_checksEveryIcEntryIncludingTheLaterBatches` |
| 6-7 | `uninitialized-local` | `Groth16Verifier.verify` (`pairs`, `n`) | **refutado**: los cuatro pares se cuentan; quitar uno cambia el veredicto de `true` a `false` | `verify_theAccumulatorStartsEmptyAndAllFourPairsAreCounted` |
| 8 | `unused-return` | `Groth16Verifier._accepted` | **refutado**: el booleano descartado es el *producto* del emparejamiento, no un veredicto sobre la clave; exigirlo rechazaría claves válidas | `accepted_theDiscardedValueIsTheProductNotTheVerdict` |

Los ocho hallazgos de §2.2 quedan así cerrados como **ruido de la herramienta o
residual ya conocido**, y ninguno pide corrección por sí mismo. El triaje destapó
una cosa más, que no es de §2.2 y que ya estaba abierta: el test 4-5, al empujar
el acumulador de `_wellFormed` con una clave hecha **sólo de identidades**,
reproduce `P-08` en el árbol actual (§5.4).

### 5.2 Los dos `reentrancy-balance` (High)

El detector es estructural y acierta en la estructura: `withdraw`, `debit` y
`payFee` escriben storage **y después** llaman al token, y el token puede llamar
de vuelta. Lo que no puede ver es si la llamada de vuelta consigue algo, y eso es
lo que miden los cinco tests:

- **§2.2#1, `_transferOut`, cobrar dos veces.** El validator deposita 1.000 y el
  token arma un hook que llama a `withdraw(1_000)` desde dentro del `transfer`.
  Medido: el hook **sí** entra (`hookCalls == 1`) y el `withdraw` interno
  **revierte** (`lastHookOk == false`) porque el escrow ya vale cero; el pago sale
  una vez y el vault queda a cero. No hace falta lock: el orden de las sentencias
  es la cerradura.
- **§2.2#1b, la puerta del manager.** El mismo hook apunta a
  `AVIPValidatorManager.slash` en vez de a `withdraw`, para ver si la reentrada
  abre la puerta del que mueve escrow ajeno. Revierte por autorización
  (`NotSlashAuthority`): son dos cerraduras distintas —orden de escrituras y
  control de acceso— y aguantan las dos.
- **§2.2#2(a), `_pullTo`, un depósito anidado.** Aquí no hay lock y no lo hay a
  propósito: lo que rechaza el depósito anidado es el **delta**. El `deposit(100)`
  externo mide 150 (100 propios + 50 que el token deposita dentro), así que
  revierte con `InexactTransfer(100, 150)` y arrastra consigo el frame interno.
  Después del revert no queda nada: escrow 0, `heldUnits` 0, el token otra vez en
  el validator, y el contador del hook a cero porque su frame también revirtió.
- **§2.2#2(b), el residual.** Un token que reentra **y además quema desde el
  vault** vuelve a hacer el delta exacto: el `deposit(100)` externo se acredita
  entero y `totalEscrowedUnits` (150) supera a `heldUnits` (100). Eso se afirma en
  el test, no se argumenta: el chequeo mira el número correcto y el adversario
  puede fabricar ese número. Lo que **no** hace es tocar el escrow de un tercero:
  el validator retira sus 100 íntegros y el único saldo que no se puede honrar es
  el que el propio token se acreditó. Queda como **asunción de despliegue** —el
  token del vault se fija en el constructor y no hay setter—, y su sitio es la
  cabecera del contrato, no este fichero (§4.3).
- **§2.2#2(c), el fee.** El hook apunta a `payFee` desde dentro del `transferFrom`
  que paga la deuda: la llamada de vuelta la hace el **token**, que no es el
  manager, así que la puerta no se abre. Se comprueba además el camino bueno: el
  sink cobra una vez, el escrow baja una vez y `isBacked` sigue siendo cierto.

### 5.3 `reentrancy-no-eth` en `_send` (Medium)

`_send` escribe `_nextNonce` y después llama al messenger en un bucle, así que la
pregunta es **cuándo** se escribe. Se responde con un messenger que reentra desde
`sendCrossChainMessage` —la misma posición que el real, donde la entrega al
destino ocurre antes de que el envío retorne—: el `send` interno sale con nonce
**1**, no con el 0 del externo, y el contador termina en 2; los dos mensajes
llevan ids distintos. La otra mitad: un messenger que revierte en su primer envío
deja el contador en 0, porque el incremento vive en el mismo frame que la llamada
y se deshace con ella. No se pierde un nonce por un mensaje que nunca salió y no
se repite uno por un mensaje que sí salió.

### 5.4 Los cuatro `uninitialized-local` y el `unused-return`

Los cuatro avisos son la misma pregunta formulada dos veces: en Solidity un local
de tipo valor **empieza en cero por regla del lenguaje**, así que lo interesante
no es la declaración sino el uso —¿arranca vacío de verdad el acumulador, y se
añaden de verdad todos los pares?— y para `pairs` ni eso: `pushPair` escribe seis
palabras por par y `pairingCheck` lee exactamente `n`, así que el array no necesita
valor inicial en ningún momento.

- **`verify`**: con `alpha1 = -G1`, `beta2 = gamma2 = delta2 = G2` e `ic = [-G1]`,
  el producto `e(-a,b)·e(α,β)·e(vk_x,γ)·e(c,δ)` vale uno **sólo si los cuatro
  pares se cuentan**; quitar uno cualquiera lo deja distinto de uno. El test afirma
  las dos cosas: `verify(G1, G2, 3·G1, [])` es `true` y el control
  `verify(G1, G2, G1, [])` es `false`. Si el acumulador se quedara en cero, o si se
  tomara el atajo `n == 0`, el control también sería `true`.
- **`_wellFormed`**: una clave con siete compromisos vacía el lote de cuatro pares
  **dos veces**; se coloca un punto fuera de curva (`(1, 3)`: `9 ≠ 1 + 3`) en el
  primer lote, en el segundo y en el resto final, y se rechaza en las tres
  posiciones. El `n` se reinicia entre lotes y no se salta ninguna entrada.
- **`unused-return`**: el booleano que `_accepted` descarta es el valor del
  producto, y una clave bien formada no tiene por qué hacerlo uno. El test instala
  una clave cuyo producto es `e(G1,G2)³ ≠ 1` —el constructor la acepta— y mide
  aparte, contra la precompila, que ese `false` es el producto y no un veredicto.
  Un constructor que exigiera `value` rechazaría **todas** las claves.

Lo que sí aparece al empujar el acumulador hasta el final es lo que el comentario
de `Groth16Verifier.verify` da por imposible: `pushPair` **salta** un par identidad
en vez de rechazarlo, así que una clave hecha sólo de identidades pasa
`_wellFormed`, el constructor la instala, y entonces `verify` toma su rama `n == 0`
y contesta `true` para cualquier statement
(`wellFormed_theAllIdentityKeyIsAcceptedAndThenVerifiesAnything`, renombrado a
`…IsRefused` cuando el arreglo entró el 2026-11-02). Es **`P-08`**,
ya abierto con carril `T1-M1` en `open-items.md` —y ya corregido en el árbol, con
la fila reclasificada—, y lo que este apartado aportó fue el PoC ejecutable, que
es lo que le faltaba para poder decidir sin volver a
`audit-2026-10-20-in-progress.md:560`.

**La clase es mayor que ese PoC, y eso cambia el arreglo.**
`docs/audit/p08-degenerate-keys.md` la deriva de la ecuación en vez de del
ejemplo, y encuentra **dos** familias degeneradas: la de aquí (`gamma2` en el
infinito y `alpha1`/`beta2` también) y una segunda en la que **ningún punto de la
clave es la identidad** —`ic[1..]` en el infinito, ningún word atado, y la
relación `e(α,β)·e(ic[0],γ) = 1`—, que ninguna comprobación «rechaza la
identidad» detecta. `test/P08DegenerateKey.t.sol` ejecuta las cinco variantes
(tres de la primera familia, la de la identidad ausente, y una parcial donde la
clave ata tres words de cuatro) y trae el test de regresión **sin gate** desde el
2026-11-02, con el arreglo mínimo ya aplicado (`p08-degenerate-keys.md` §4.1).
`P-08` salió de `T1-M1` por decisión 7 de `team1-reserved-work.md` §6; lo que
queda es el re-anclaje, no la corrección.


### 5.5 Lo que este §5 no decide

- No se aplica corrección ni se añade supresión. Los dos `reentrancy-balance`
  siguen apareciendo en la próxima corrida del workflow, y deben: el detector no
  sabe nada de lo que se ha medido aquí.
- El residual de §5.2 no pide fila nueva en `open-items.md`: es una **asunción de
  despliegue** («el token del vault no es hostil»), y su sitio es la cabecera de
  `AVIPStakeVault`, junto a las que ya están escritas allí. Escribirla toca un
  contrato y un contrato toca el ancla: pide el re-anclaje único, que hoy no está
  abierto (clase `B` = 0 filas).
- `P-08` salió de `T1-M1` el 2026-11-02 (decisión 7 de `team1-reserved-work.md`
  §6) y su corrección está aplicada en el árbol: este documento no lo movió de
  carril, lo movió el owner.


### 5.6 Supuestos documentados y hallazgos informativos nuevos (2026-12-10)

Estas entradas acompañan a `TR-002` y no cambian código ni veredictos de
Slither.

| Tema | Clase | Registro |
|---|---|---|
| `AVIPBurnSink.receiveFunds` es permissionless | Informativo | Puede inflar `totalBurned` y `FundsBurned` con tokens propios. No roba fondos del protocolo ni abre una ventana entre la transferencia y la notificación del vault, que son atómicas. Las métricas de slashing deben salir de los eventos del vault. |
| `AVIPBurnSink` confía en el retorno de `burn` | Supuesto de token | No mide el delta de su propio saldo. Un token que devuelve `true` sin quemar hace mentir a `totalBurned`; el control negativo de `TR-002` lo demuestra. Es un ítem de la base de auditoría, no una corrección aplicada. |
| `deposit` y `payFee` no siguen CEI | Documental | Llaman a `_pullTo` antes de escribir su contabilidad; la protección es el chequeo `received == amount`. El encabezado de `AVIPStakeVault` fue corregido. |
| Token de Fuji | Supuesto de despliegue | `MockBurnableERC20` con `mint` público; el stake de testnet no tiene valor económico. Pendiente en el paper. |
| Supuestos del token | Supuesto de despliegue | Sin hooks, sin fee-on-transfer, sin rebase, `burn` conforme; un proxy actualizable depende de su administrador. Documentado en el NatSpec de vault y sink. |

La evidencia de los controles negativos y la suite parametrizada está en
`docs/audit/test-registry/TR-002.md`.
