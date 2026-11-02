# Cobertura — la que se midió, con el denominador al lado

Fecha: 2026-11-02. Implementa `R6-35` (rec. #12 del informe de 2026-11-02) **a
medias**, y la mitad que falta se dice aquí abajo en vez de en una nota al pie.

## 1. Contratos (medido)

```bash
cd integrations/avalanche
forge coverage --report summary        # forge 1.5.1 (b0a9dd9), solc 0.8.33
```

Forge avisa al empezar: `optimizer settings and viaIR have been disabled for
accurate coverage reports`. Eso cambia el gas, **no** la cobertura: son las
mismas ramas, contadas con el mismo instrumento.

| Fichero | Líneas | Sentencias | Ramas | Funciones |
|---|---|---|---|---|
| `AVIPBurnSink.sol` | 100.00% (11/11) | 100.00% (15/15) | 100.00% (4/4) | 100.00% (2/2) |
| `AVIPCollusionAlertChannel.sol` | 100.00% (18/18) | 100.00% (16/16) | 100.00% (3/3) | 100.00% (5/5) |
| `AVIPCommitmentRelay.sol` | 100.00% (29/29) | 100.00% (29/29) | 100.00% (6/6) | 100.00% (7/7) |
| `AVIPMessageCodec.sol` | 100.00% (46/46) | 95.45% (63/66) | 82.35% (14/17) | 100.00% (11/11) |
| `AVIPMessageEndpoint.sol` | 93.55% (58/62) | 92.42% (61/66) | 61.54% (8/13) | 100.00% (11/11) |
| `AVIPRegistry.sol` | 100.00% (114/114) | 99.21% (126/127) | 96.43% (27/28) | 100.00% (20/20) |
| `AVIPSlashingChannel.sol` | 100.00% (23/23) | 100.00% (22/22) | 100.00% (3/3) | 100.00% (6/6) |
| `AVIPStakeVault.sol` | 100.00% (95/95) | 99.16% (118/119) | 95.45% (21/22) | 100.00% (18/18) |
| `AVIPValidatorManager.sol` | 100.00% (61/61) | 100.00% (75/75) | 100.00% (17/17) | 100.00% (10/10) |
| `verifiers/Bn254.sol` | 95.24% (40/42) | 92.86% (52/56) | 80.00% (8/10) | 100.00% (7/7) |
| `verifiers/Groth16Verifier.sol` | 100.00% (62/62) | 97.06% (66/68) | 77.78% (7/9) | 100.00% (13/13) |
| **`contracts/` (11 ficheros)** | **98.93% (557/563)** | **97.57% (643/659)** | **89.39% (118/132)** | **100.00% (110/110)** |

La fila `Total` que imprime forge dice **11.92% (1748/14665)**, y no es una
contradicción: ese denominador incluye los 78 ficheros del proyecto —
`test/` (mocks y helpers), `scripts/` y las librerías de prueba. Un 11.92% con
`contracts/` al 98.93% no mide un contrato poco probado: mide cuánto código de
prueba hay. Las dos cifras dicen cosas distintas y por eso están las dos.

Los dos ficheros por debajo de 100% en líneas son los que manejan entradas que
el arnés no puede construir sin salirse del dominio:

- `AVIPMessageEndpoint.sol` (93.55%): el endpoint rechaza configuraciones
  vacías y orígenes no permitidos; las ramas de `PartialConfiguration` y
  `EmptyConfiguration` sólo se alcanzan desplegando mal a propósito.
- `Bn254.sol` (95.24%): las ramas de punto en el infinito y de coordenadas fuera
  de rango; llegar a ellas con datos válidos es imposible, y con inválidos el
  propio verificador las corta antes.

Esto **no** es una excusa: es la lista de lo que el arnés no toca, para que quien
lea el 98.93% sepa qué hay dentro.

## 2. Rust (no medido, y por qué)

No hay cifra de `cargo-tarpaulin` ni de `cargo-llvm-cov` en este documento:
ninguno de los dos está instalado en esta máquina y añadir uno pide un pin nuevo
(`cargo install` o `taiki-e/install-action` por SHA) que este paso no tenía
presupuestado. Los cuatro crates sí se compilan y se prueban en
`.github/workflows/ci-rust.yml`; lo que falta es el porcentaje.

Queda como resto explícito de `R6-35`: **contratos sí, Rust no**. Un informe que
dijera «cobertura hecha» con esto sería falso por omisión, que es la peor clase.

## 3. Qué no se hace con estas cifras

- No se convierten en umbral de CI. Un `--fail-under` sobre `contracts/` al 98%
  bloquea la rama por una línea de `error` que nadie piensa cubrir; el gate
  sellado ya dice lo que importa (38 scripts, 0 DRIFT).
- No se comparan con el paper. El paper cita gas, no cobertura.
- No se publican como badge: eso es `R6-34`, y espera al commit del DOI en
  `main`.
