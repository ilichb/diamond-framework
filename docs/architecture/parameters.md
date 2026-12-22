# Referencia de parámetros — qué hace cada uno y cómo varía

**Para:** revisión de contratos (Blas / Avalanche Latam) y cualquier lector nuevo.
**Estado:** guía de orientación; no añade claims al paper ni cambia el ancla. La fuente de verdad es el código, los tests y el paper; donde haya duda, mandan ellos.
**Fecha:** 2026-12-22
**Relacionado:** [trazabilidad de contratos](contract-traceability.md) · [escenarios calculados](parameter_scenarios.txt) · [plan de implementación](implementation-plan.md) · [paper §6](../paper/main.tex)

## 1. La confusión más común: hay cuatro “capas” de parámetros

Antes de mirar valores, separa **cuándo y quién** fija cada número:

| Capa | Ejemplos | ¿Se puede cambiar en runtime? | Qué lo cambia |
|---|---|---|---|
| **Constante de protocolo/génesis** | `THETA`, `CR_INF`, `S_MIN`, `THETA_R`, `F0_STAR`, `EJECTION_SURCHARGE`, `TENSOR_SIZE`, `GAMMA_BPS`, `MAX_DELTA_ENTRIES`, `CHANGE_DELAY` | **No** | Requiere nuevo despliegue (y, si cambia una cantidad del paper, revisión/re-ancla) |
| **Inmutable de despliegue** | `sourceChainId`, `formulaDigest`, `guardian`, `WAD_PER_UNIT`, `token`, `sink`, `registry`, `slashAuthority`, `custody`, `TELEPORTER`, `LOCAL_BLOCKCHAIN_ID` | **No** | Se elige al desplegar; otro valor = otro contrato/despliegue |
| **Por época** | `root` (keccak), `statementRoot` (Poseidon), `changedEntries`, `latestEpoch` | **Sí, por época** | `sequencer` publica con `postCommitment`; génesis exige `changedEntries=500`, luego `<=50` |
| **Por validador / estado** | `stakeOf`, `requiredStake`, `ejectionsOf`, `isAdmitted`, `escrowed`, `withdrawable` | **Sí** | `admit`, `slash`, `deposit`, `withdraw`; `_ejections` es monótono y no se resetea |

Y una capa de **roles**: `sequencer`, `guardian`, `verifier`, `slashAuthority`, `custody`; los roles de registro (`sequencer`, `verifier`) se rotan con propuesta del `guardian` + `CHANGE_DELAY = 2 days`; `guardian`, `slashAuthority` y `custody` se fijan en constructor.

## 2. Parámetros económicos (los que más se consultan)

Todos están en [`AVIPValidatorManager.sol`](../../integrations/avalanche/contracts/AVIPValidatorManager.sol), en WAD (`1e18`). No tienen setter.

| Símbolo | Valor | Qué es | Cómo se usa / varía | Dónde |
|---|---:|---|---|---|
| `THETA` | `1e18` (1.0) | Coste objetivo de ataque `CoA(i) = S_f(i) + C_R(T(i)) >= Theta`; congelado en génesis | El paper lo escribe `Theta(t)`; la implementación de referencia lo fija en 1.0; no es un parámetro de gobernanza | `AVIPValidatorManager.sol:64`; paper Payment Rule |
| `CR_INF` | `8e17` (0.8) | Saturación de `C_R(r) = CR_INF * r / (1 + r)` | `C_R` crece con `r` y tiende a 0.8; `S_MIN = Theta - CR_INF = 0.2` | `:68`, `collateralFor` `:179` |
| `S_MIN` | `2e17` (0.2) | Piso de stake `S_f*(r) = max(S_MIN, Theta - C_R(r))` | **Inerte** en el dominio admisible: `Theta - C_R(r) > 0.2` para todo `r` finito (`C_R(r) < 0.8`). Existe para que el `max` del paper sea explícito si algún día se sube el piso | `:72`, `requiredStakeFor` `:189` |
| `THETA_R` | `5e17` (0.5) | Umbral mínimo de norma del validador `T(i) >= Theta_r` | **`[CONJECTURE]`** del paper; no se deriva de primeros principios. Cambiarlo cambia el dominio admisible, el stake mínimo y el fee óptimo; el manager lo comprueba (no el circuito) | `:78`, `admit` `:249` |
| `F0_STAR` | `5e16` (0.05) | Precio uniforme de participación `F_0*` que cobra el vault (`payFee`) | El óptimo del paper en el dominio es `0.07666…`; se despliega `0.05` como **lower bound** individualmente racional y seguro (decisión de diseño, no medición) | `:88`; `AVIPStakeVault.payFee` `:409` |
| `EJECTION_SURCHARGE` | `1e17` (0.1) | Recargo **κ** por cada eyección previa | `requiredStake = S_f*(r) + ejections * κ`; `κ=0.1` es **constante de despliegue sin valor en el paper** (el paper solo nombra el término). El crédito `C_R(r)` no cambia; `collateralOf` se deriva de `requiredStakeFor`, no de `Theta - requiredStake` | `:105`; `admit` `:257`; `slash` `:295` |

### Fórmulas y lo que se mueve con cada una

```text
C_R(r)   = CR_INF * r / (1 + r)       [WAD, floor]
S_f*(r)  = max(S_MIN, THETA - C_R(r)) [WAD, floor]
CoA(i)   = S_f(i) + C_R(T(i))         [= THETA cuando no hay recargo]
required = S_f*(r) + n_ejections * κ   [lo que se exige en la próxima admisión]
```

- **`r` sube** → `C_R` sube, `S_f*` baja, `CoA` se mantiene en `THETA` (sin recargo); el stake exigido baja y el colateral reputacional sube.
- **`Theta_r` sube** → el dominio admisible se estrecha; el stake mínimo `S_f*(Theta_r)` baja (porque `C_R(Theta_r)` sube); el fee óptimo se mueve; la elección `0.5` es una conjetura.
- **`κ` sube / hay más eyecciones** → `required` y `CoA` suben linealmente (`THETA + nκ`); `C_R(r)` y `collateralOf` no cambian. Ejemplo: `r=0.5`, 1 eyección → `required=0.8333…`, `CoA=1.1`; 3 eyecciones → `required=1.0333…`, `CoA=1.3`.
- **`F0_STAR`** se cobra por llamada a `payFee`; el vault no lleva un ledger por época: la política de “una vez por época” es del llamador. En token de 6 decimales, `units = F0_STAR / WAD_PER_UNIT` (abajo).
- **`S_MIN`** no se activa en el dominio actual; si se elevara por encima de `Theta - CR_INF = 0.2`, empezaría a morder.

Los escenarios numéricos exactos (aritmética entera, `floor`) están en [`parameter_scenarios.txt`](parameter_scenarios.txt), generados por [`parameter_scenarios.py`](parameter_scenarios.py). Son **ejemplos aritméticos**, no mediciones.

> **Ojo con `collateralOf`**: cuando hay recargo, `Theta - requiredStake` puede ser negativo (p. ej. `r=0.5`, 3 eyecciones: `1 - 1.0333 = -0.0333`). El contrato **no** usa esa resta para el crédito: guarda `_requiredStakes` y devuelve `_requiredStakes - ejections*κ`, que es exactamente `S_f*(r)`; por eso el crédito no se vuelve negativo.

## 3. Dominio de la norma: tres comprobaciones distintas

No es un solo `0 <= T < 1`; hay tres fronteras y conviene no mezclarlas:

| Frontera | Valor | Dónde se comprueba | Qué rechaza |
|---|---:|---|---|
| `MAX_NORM` | `2^64` | `AVIPRegistry.verifyThreshold` antes de decodificar/pairing (`:85`, `:443`) | `certifiedNorm >= 2^64`; también evita la maleabilidad `c + k*r` de P-13 |
| `< WAD` | `1e18` | Circuito M4d (`WAD - norm - 1 < 2^60`; P-33) | Normas `>= 1.0` (el circuito no tiene lower bound explícito; ver T2g) |
| `>= THETA_R` | `5e17` | `AVIPValidatorManager.admit` (`:249`) | Normas por debajo del umbral; el circuito no lo mira a propósito |
| `TENSOR_SIZE` / `GAMMA` | `500` / `0.10` → `50` | `AVIPRegistry.postCommitment` (`:70-79`, `:349-353`) | Génesis con `changedEntries != 500`; épocas posteriores con `changedEntries > 50` |

- **M4d (camino entregado):** el manager **no** comprueba `< WAD`; lo hacen el circuito y el guard del registro (`MAX_NORM`). El umbral `>= Theta_r` lo comprueba el manager. El circuito no ve `Theta_r`.
- **T2g (prototipo de inclusión, no producción):** sin circuito, el manager de inclusión añade `certifiedNorm < WAD` además de `>= Theta_r`; si se adopta la Opción A, ese check pasa a ser obligatorio en el manager.
- **`T(i)` no es `||T||_F`:** `T(i)` es la norma por validador que se admite y se precio; `||T||_F` es la cantidad global del tensor de 500 entradas. Confundirlas es el error P-03; el circuito M4d certifica `T(i)`, no la norma de Frobenius.

## 4. Unidades: WAD, `WAD_PER_UNIT` y redondeo

- El manager y el vault razonan en **WAD** (`1e18`); el token tiene sus **unidades base** (p. ej. 6 decimales → `1 unit = 1e12 WAD`).
- `WAD_PER_UNIT` es **inmutable de despliegue** en [`AVIPStakeVault.sol`](../../integrations/avalanche/contracts/AVIPStakeVault.sol) (`:134`); el constructor exige `ONE % WAD_PER_UNIT == 0`. Para un token de 6 decimales es `1e12`.
- `deposit(units)` acredita exactamente lo recibido (mide delta de balance); `escrowed(v) = units * WAD_PER_UNIT`; `withdraw` devuelve unidades y respeta `withdrawable`.
- `slash` pide `debit(amount)` y el vault **redondea hacia abajo** a unidades (`_floorUnits`); el remanente queda como exceso retirable, del lado que mantiene `escrowed >= stakeOf`.
- `payFee` cobra `F0_STAR / WAD_PER_UNIT` unidades; si redondea a cero revierte `FeeRoundsToZero` (con 6 decimales y `F0_STAR=0.05` son 50,000 units).
- Ejemplo: `S_f*(0.5)=0.733333333333333334 WAD` no es entero en unidades de 6 decimales; se deposita `733,334` unidades (redondeo hacia arriba del lado del validador). Por eso un test usa `_unitsCovering`, no `floor`.

## 5. Qué varía por época y por validador

**Por época** (solo `sequencer` con `postCommitment`):
- `root` (keccak, para `verifyEntry`/fraude) y `statementRoot` (Poseidon, para `verifyThreshold`/M4d): **dos slots distintos** (P-16), no son intercambiables.
- `changedEntries`: el génesis debe ser `500`; después `<=50` (`GAMMA_BPS=1000/10000`, `MAX_DELTA_ENTRIES=50`). **Es un conteo declarado por el sequencer**; el contrato no verifica que el delta real sea ese (P-12 abierto). No confundir “dentro del presupuesto” con “delta ligado”.
- `latestEpoch` avanza secuencialmente; `epoch` no puede saltar; `sourceChainId` y `formulaDigest` deben coincidir con los inmutables del despliegue.

**Por validador**:
- `stakeOf` = `financialStake` declarado en la última admisión; `requiredStake` = el récord de esa admisión (`S_f* + surcharge`); `ejectionsOf` = contador monótono; `isAdmitted`; `collateralOf` = `C_R(r)` derivado; `escrowed`/`withdrawable` en el vault.
- En `slash`: se toma **todo** el récord (`available = stakeOf`), se pone `_stakes=0`, se debita el vault y, si estaba admitido y `stake < required`, se marca no admitido y `_ejections++`.
- **`requiredStake(v)` no se reescribe en el slash**: conserva el récord de la admisión anterior. La **siguiente** admisión calcula `requiredStakeFor(norm) + ejectionsOf(v)*κ`; tras re-admitir, `requiredStake(v)` ya refleja el nuevo récord. Esto es M9c y está cubierto por tests.
- No hay cooldown ni exit queue para retirar; `withdraw` solo deja retirar lo que no está detrás de `stakeOf`. El slashing lo decide `slashAuthority`; el manager no decide fraude.

## 6. Parámetros de operación / mensajería (no económicos)

| Parámetro | Valor | Dónde | Nota |
|---|---:|---|---|
| `CHANGE_DELAY` | `2 days` | `AVIPRegistry` `:134` | Retardo para ejecutar una rotación propuesta por `guardian`; constante de despliegue, no parámetro del modelo |
| `REQUIRED_GAS_LIMIT` | `300_000` | `AVIPMessageEndpoint` `:73` | Parámetro de ingeniería del transporte; no es constante del protocolo |
| `THRESHOLD_SCALE` | `1e4` | `AVIPMessageCodec` `:80` | Escala de los `q99` de alertas de colusión (4 decimales) |
| `KIND_MAX` | `3` | `AVIPMessageCodec` `:75` | Tipos: 1 commitment, 2 collusion alert, 3 slashing notification |
| `TENSOR_SIZE` | `500` | `AVIPRegistry` `:70` | `C·D·H` del tensor |
| `GAMMA_BPS` / `BPS_DENOMINATOR` | `1000` / `10000` | `AVIPRegistry` `:73-76` | `γ = 0.10`; `MAX_DELTA_ENTRIES = 50` |
| `MAX_NORM` | `1 << 64` | `AVIPRegistry` `:85` | Límite de codificación/maleabilidad, no umbral económico |
| `guardian` | inmutable | `AVIPRegistry` `:126` | Propone cambios de `sequencer`/`verifier`; no puede ser `sequencer` (`P-10`) |
| `slashAuthority` | constructor | `AVIPValidatorManager` `:117` | Única dirección que puede llamar `slash`; en Fuji, Safe 2-of-3 (documentado en el README) |

## 7. Cómo lo compruebo yo (comandos)

```bash
cd integrations/avalanche
forge test --match-path test/AVIPValidatorManager.t.sol -vv   # fórmula, dominio, surcharge, re-admisión
forge test --match-path test/M8StakeVault.t.sol -vv           # vault, unidades, custodia, slashing
forge test --match-path test/AVIPRegistry.t.sol -vv           # epochs, roots, changedEntries, autoridad
python3 docs/architecture/parameter_scenarios.py             # tabla aritmética de escenarios
```

Tests relevantes: `test_collateralFor_atThetaR`, `test_requiredStakeFor_*`, `test_admit_*`, `test_ejection_*`, `test_rejection_*`, `test_constructor_*` y la suite de invariantes `test/invariant/AVIPInvariants.t.sol` (que asume `isAdmitted => escrowed >= stakeOf`).

## 8. Qué NO es un parámetro (y evita confusiones)

- `Theta` **no** es un knob de gobernanza en runtime: el paper lo escribe `Theta(t)`; el código lo congela en `1e18` al desplegar; cambiarlo = nuevo despliegue.
- `THETA_R` **no** se deriva del paper: es `[CONJECTURE]`; el código lo fija en `0.5`.
- `F0_STAR=0.05` **no** es el óptimo `0.07666…`; es el lower bound desplegado.
- `EJECTION_SURCHARGE=0.1` **no** es una cantidad del paper; es una constante de despliegue (el paper solo nombra `κ`).
- `MAX_NORM=2^64` **no** es el umbral de admisión; el umbral es `THETA_R` y el dominio del circuito es `<WAD`.
- `changedEntries` **no** prueba el delta real; solo declara un conteo dentro del presupuesto (P-12).
- `root`/`statementRoot` **no** son la misma raíz: keccak para fraude/inclusión; Poseidón para M4d (P-16).
- `S_MIN` **no** muerde en el dominio actual: `Theta - C_R(r) > 0.2` para todo `r` finito.

Si algo de esto no coincide con lo que estás leyendo en el código o en el paper, dímelo: la idea es que este documento sea el mapa y el código la fuente, no al revés.
