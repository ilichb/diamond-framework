# Análisis estático informativo — Slither y Aderyn

Fecha: 2026-11-02. Rama `research/audit-r6-2026-11-02` (base `8020fde`, la punta de
`wip/v0.2.3`). Implementa `R6-37` (rec. #14 del informe de 2026-11-02) como
**señal, no como veredicto**: este documento reúne la salida cruda de las
herramientas y **no clasifica nada**. Ningún hallazgo de aquí es todavía un
defecto, ni un falso positivo: eso lo decide el owner leyendo la lista, y hasta
que lo decida `docs/audit/open-items.md` no gana filas por estas herramientas.

El workflow que lo produce es `.github/workflows/ci-static.yml`, y es un fichero
**nuevo**: `audit-gate.yml` (par 7 del ancla) no se toca, y los dos jobs llevan
`continue-on-error` porque un analizador que bloquea la rama se desactiva en una
semana.

## 1. Herramientas, versiones y ejecución

| Herramienta | Versión | Cómo se fijó | Estado local |
|---|---|---|---|
| Slither | 0.11.6 | `slither-analyzer==0.11.6` (pip) | ejecutado, 53 hallazgos |
| solc | 0.8.33 | el del repo (`foundry.toml`) vía `solc-select` | usado por Slither |
| Aderyn | 0.3.4 | tarball `aderyn-linux-amd64.tar.gz`, sha256 `5b8cd906d294770d0cfe48f3ff23bebd776555ac65abeb63b35df9de49de982d` | **bloqueado en esta máquina** (§3) |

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

## 3. Aderyn: bloqueado en esta máquina, cubierto por CI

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

El job `aderyn` de `ci-static.yml` sí lo ejecuta: el runner `ubuntu-latest` es
24.04 (glibc 2.39) y el tarball va **verificado por sha256** en el propio paso, así
que la primera corrida del workflow producirá el `report.md` como artefacto. Ese
informe se añadirá aquí en cuanto exista.

## 4. Qué pasa ahora

1. El owner lee §2.2 y decide, hallazgo a hallazgo, si es defecto, decisión
   consciente o ruido de la herramienta. **Nada se ha marcado como falso
   positivo**, ni siquiera lo que parece obvio.
2. Lo que resulte ser un defecto entra en `open-items.md` como fila propia, con
   su carril (`L0`…`L7`, o el reservado si toca `src/zk`/pausa/rotación).
3. Lo que resulte ser una decisión consciente se documenta **en el contrato**,
   no aquí: este fichero caduca con la siguiente corrida del workflow.
4. El workflow no se vuelve bloqueante hasta que el owner lo diga. Antes de eso,
   `continue-on-error` es la línea que separa «señal» de «ruido con autoridad».
