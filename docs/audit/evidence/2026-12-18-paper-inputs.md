# Inputs editoriales verificables para el paper v0.3.0 (2026-12-18)

**Rama:** `audit/gap01-numbers`. **Commit base de `main.tex`:** `45e1fde`;
**rama actual al preparar:** `7758f2b` (solo añade el plan de release y las
decisiones abiertas; `docs/paper/main.tex` sin cambios, por lo que las líneas
citadas siguen siendo válidas).
**Ámbito:** solo este documento. No se editó `docs/paper/main.tex`,
`claim-registry.csv`, el F-log, tests, contratos ni el ancla.
**Modo de trabajo:** el repositorio real fue de solo lectura en este sandbox; el
documento se preparó en un clon de trabajo con la misma ruta relativa. La
integración la hace el hilo principal.

**Regla de lectura:** cada cifra propuesta va con archivo y línea. Lo que no está
en un archivo committed no se usa. Las etiquetas `Verified`, `Measured`,
`Estimated`, `Design`, `Deferred` y `[CONJECTURE]` no se mezclan. **Halmos no está
concluido a este commit**; el agente `halmos` está trabajando en paralelo y su
resultado final se integra después (ver §8).

---

## 0. Resumen ejecutivo

| Bloque | Estado real a `45e1fde` | Evidencia | Afirmable en v0.3.0 | No afirmable |
|---|---|---|---|---|
| Fuji 2026-12-16 | Ejecutado; **testnet**, dev key, mock token, 1 validador | `docs/audit/fuji-20261216.md` | epoch 0, 1 admisión, negativos, slash 2-de-3 Safe, 1e18 quemado | mainnet, producción, ceremonia, stake real, población, transporte, ACP-99, auditoría |
| Foundry | **355/0/0 con RPC; 354/0/1 offline**; 16 suites | `docs/audit/evidence/2026-12-17-safefork-gap3.md` | ambos conteos con su condición; skip offline = `SafeForkTest` | “355 offline”, “sin skips”, “determinista con RPC” |
| Deep | **24/24** a `runs=512, depth=256`; muestra 20/11 | `docs/audit/test-registry/TR-003.md` | fuzzing acotado; tasa efectiva = muestra, no agregado | prueba, cobertura de 512, `<0.3%` o “80–100% agregado” |
| Halmos | **Inconcluso** (rama con `fail flag`; `HALMOS_EXIT=124`) | `docs/audit/test-registry/TR-001.md`; TR-002/003 | “undecided/timeout”; no corrió sobre la suite parametrizada | “Halmos passed”, “verificado simbólicamente”, “8/9 invariantes” |
| Lean | **7 teoremas** de modelos algebraicos; repo separado | `~/Escritorio/diamond-lean` | 7 teoremas, build registrado, sin `sorry`, axiomas estándar | protocolo/RMT/circuito/contratos formalizados; auditoría |
| AI disclosure | Aprobada en README el 2026-12-11; **no está en el paper** | `README.md:366-374` | disclosure de herramientas, responsabilidad del autor | autoría de la IA; “todo verificado por IA” |
| M4d / M4b | M4d **4,827**; V3/M4b **94,438**; V3 prove mediana **3.994 s** | `2026-12-17-m4d-constraints.md`; `2026-12-17-m4b-prove.md` | etiquetas por circuito; 4,827 M4d; 3.994 mediana/rango V3 | 94,438 como M4d; 3.9 como mediana; 286,144 como M4d |

**Alerta de coherencia (bloqueo editorial):** el paper llama “delivered” a V3 en
las líneas **43, 93, 537, 1500 y 1505**, y la línea **559** dice “The protocol
adopts V3 with direct Groth16”, mientras la línea **465** dice que el circuito
entregado es **M4d** y la **467/555** que V3 ya no es el statement admitido. Eso
hay que resolverlo en la edición única antes de v0.3.0. Texto exacto en §4.

---

## 1. Mapa de ubicaciones en `docs/paper/main.tex`

Líneas del commit `45e1fde`. Al insertar subsecciones, los números posteriores
se desplazan; se dan anclas de texto además de línea.

| Línea | Sección | Qué falta / qué corregir | Acción propuesta |
|---:|---|---|---|
| 33 | `\date` | Fecha “October 2026” con evidencia de diciembre | Actualizar a diciembre de 2026 si se incorpora Fuji 2026-12-16 y la disclosure del 2026-12-11 |
| 43 | Abstract | “delivered V3/Groth16 … 3.9 s” | M4d 4,827; V3 94,438 con 3.994 mediana/rango; mención Fuji con dev key |
| 80 | Contributions | No menciona tests/fuzzing/Lean | Frasa opcional: tests, deep, modelos Lean con sus límites |
| 93 | Paper Structure | “the delivered repair is a V3 Poseidon-sponge circuit” | M4d entregado; V3 comparación medida |
| 103 | Paper Structure | “evaluates reproducibility, on-chain gas costs, and stability” | Añadir tests/formales/Fuji |
| 109-119 | Reproducibility | No apunta a `test-registry/`, `evidence/` ni al repo Lean | Añadir la frase de §2.6 |
| 224 | Whitewashing (tabla `tab:dt-convergence`) | `+26.6\%` | `+26.55\%` (C1) |
| 377 | Reconstruction Error (tabla `tab:tensor-error`) | `$4.8 \times 10^{-16}$` | `$< 10^{-14}$` (C2) |
| 389 | Reconstruction Error (prosa) | “relative error $4.8 \times 10^{-16}$” | “relative error $< 10^{-14}$” (C2) |
| 465 | ZK Circuit Specification | “The delivered circuit (M4d)…” sin conteo | Añadir “4{,}827 constraints, four public inputs” |
| 467 | ZK Circuit Specification | V3 como circuito anterior | Correcto; mantener |
| 532 | Tabla `tab:design-gas` | Fila V3 | Mantener V3; añadir 4,827 de M4d en prosa, no como quinta “design” (cambiaría “four designs, three sound”) |
| 537 | ZK Gas | “… it is the delivered design” | “earlier design”; añadir M4d 4,827 y 306,253 |
| 551 | ZK Option A′ | “proves in 3.9 s” | 3.994 mediana/rango |
| 555 | ZK V3 | “3.9 s proving”; figuras V3 | 3.994; añadir M4d 4,827 como circuito instalado |
| 559 | ZK Direct Verification | “The protocol adopts V3 with direct Groth16” | “adopts M4d with direct Groth16”; V3 como comparación |
| 591 | ZK Provenance | Atribuye el tiempo a `m4b_output.txt` | El tiempo no está en `m4b_output.txt`; citar `docs/audit/evidence/2026-12-17-m4b-prove.md` |
| 612 | Tabla `tab:sec4-summary` | Fila V3 3.9 s; sin M4d | 3.994; añadir fila M4d 4,827 |
| 1230 | Evaluation Scope | “three things” | Añadir tests/formales/Fuji |
| 1232-1268 | Evaluation Reproducibility | Solo scripts Python | Añadir AI disclosure y referencias de tests |
| 1305/1307 | Fin de On-Chain Gas / inicio Stability | Hueco para tests/formales | Insertar `\subsection{Contract and Formal Evidence}` |
| 1319 | Deferred Benchmarks | Los párrafos Fuji están aquí (1329-1333) | Mover a nueva `\subsection{Fuji Testnet Runs}` |
| 1329-1333 | Deferred Benchmarks | Fuji phase 1/2 | Mover; añadir run 2026-12-16 |
| 1335 | Summary | Nueva subsección antes | Insertar Fuji antes de 1335 |
| 1351 | Tabla `tab:sec9-summary` | Fila V3 3.9 s; sin Foundry/deep/Halmos/Lean/M4d/Fuji | 3.994; añadir filas |
| 1398 | Limitations | “no admission has been certified on chain” | **Falso tras el run 2026-12-16**; reemplazo en §2.1 |
| 1500 | Conclusion | “delivered V3 circuit” | M4d entregado; V3 comparación; Fuji |
| 1505 | Conclusion | “delivered V3 circuit … floor norm” | M4d 4,827; V3 como anterior |
| 1527-1537 | Open Problems | Halmos no aparece | Añadir bullet Halmos undecided |
| 1557 | Tabla `tab:sec11-summary` | “V3 measured; dev-key verifier…” | M4d instalado/V3; run Fuji con un admisión/slash |
| 1571 | Cierre | “The V3 circuit is measured…” | M4d/V3 + run Fuji con dev key |

---

## 2. Bloques: comandos, salida exacta, fuente, límites y texto propuesto

### 2.1 Fuji 2026-12-16

**Fuente:** `docs/audit/fuji-20261216.md` (131 líneas).
**Estado del fichero:** líneas 3-4: “testnet demonstration; development key;
mock token; not production”, cadena 43113.

**Comandos.** No hay transcript de comandos en el fichero. El run se documenta con
hashes de transacción y lecturas de estado; no existe un comando único committed
que lo reproduzca. **No inventar un `cast ...` como si hubiera sido el ejecutado.**
Verificación posible: consultar los hashes de tx y las lecturas en el RPC/explorador
de Fuji. Los hashes están en el fichero:

```text
AVIPRegistry           0x770504520D5b478755BA31F8faC4C87d926697B3
  creation tx          0xafb776dbc40b48c65c89f6c07b4ef577531811f7579eaa92a87c95b9c300d2fc
AVIPStakeVault         0xED302CdCF9152ce6f4C4E0585C662784Afd0D48f
  creation tx          0xedd604ab587b5895bec52ba30d238ea15305ae6e905b1d6d0f8bc34af9b41cd6
AVIPValidatorManager   0xaDb97F89c746ca64aEd64d9B8Dc3608D75237674
  creation tx          0x44997adaf238adc621fabd3484ed67e717694d7667034a5d91dd244277ce7d61
```

**Salida exacta (extractos citados).** Líneas 54-55:

```text
verifyThreshold(0, validator, certifiedNorm, proof) returned true against the
installed verifier.
```

Líneas 69-73:

```text
isAdmitted(validator)   = true
stakeOf(validator)      = 1e18
requiredStakeFor(norm)  = 0.680317507197900649e18
collateralFor(norm)     = 0.319682492802099351e18
withdrawable(validator) = 0
```

Negativos, líneas 82-93: `UnknownEpoch(1)`, `false` para norm/validator
incorrectos, `AlreadyAdmitted(validator)`, `FinancialStakeNotBacked(1e18, 0)`,
`NothingToSlash(validator)`. Slash: Safe 2-de-3, dos `approveHash` y
`execTransaction` (líneas 98-103). Estado final, líneas 109-115:

```text
isAdmitted(validator)   = false
stakeOf(validator)      = 0
escrowed(validator)     = 0
vault heldUnits         = 0
sink totalBurned        = 1e18
safe nonce              = 1
validator AVAX          = 0.03999999903760160
```

Línea 118: “The full 1e18 stake was debited and burned; the validator was ejected.”

**Qué se puede afirmar.** En una deployment separada de Fuji (43113), el
2026-12-16 se desplegaron registry/vault/manager nuevos; con el verifier M4d de
clave de desarrollo y `MockBurnableERC20`, se publicó el epoch 0, se admitió un
validador (`0xD347…2F83`), se ejecutaron los negativos, un Safe 2-de-3 ejecutó el
slash y se quemó 1e18 de stake. El circuito de 4,827 restricciones y el digest del
tensor no cambian; el run usó el override `M4D_VALIDATOR` y el statement root y la
prueba son nuevos (líneas 37-41). La deployment original del 2026-10-23 no se tocó
(líneas 11-13).

**Qué NO se puede afirmar.** Producción, mainnet, ceremonia, stake económico real,
población de validadores, liveness/performance multi-validador, transporte,
ACP-99, revisión externa. La clave es de desarrollo (líneas 122-123), el token
tiene `mint` público (124-125), hubo un solo validador (126-127) y no hay
auditoría externa (128-129). Tampoco se puede presentar el run como reproducible
por un comando committed: no lo hay. El override `M4D_VALIDATOR` tiene auditoría de
cierre pendiente (ver `docs/audit/evidence/2026-12-17-diamond-status.md:48-49`).
El run nuevo **no** documenta `effectiveGasPrice` ni gas de deployment; el
“160 wei/gas” del paper (`main.tex:1303`) procede de recibos del 2026-10-23
(`integrations/avalanche/scripts/fuji_20261023/`), no de este run.

**Texto propuesto (inglés; nueva subsección antes de `Deferred Benchmarks`):**
mover las líneas 1329-1333 **tal cual** (phase 1/2, incluido el detalle del
verifier anunciado el 2026-10-24) a la nueva subsección y añadir el párrafo del
run 2026-12-16. El primer párrafo de abajo es un resumen **opcional** de phase
1/2; si se mueven las líneas tal cual, omitirlo.

```latex
\subsection{Fuji Testnet Runs}
\label{subsec:fuji-runs}

% Opcional: resumen de las líneas 1329--1333. Si se mueven tal cual, omitir.
The phase-1 deployment (2026-10-18) is a deployment and gas test, not an
incentive test: it demonstrates contract creation, role wiring, the deployment
gas of Table~\ref{tab:fuji-gas}, the \texttt{verifier = address(0)} guard, and
the C-Chain block-time sample. It does not demonstrate incentive compatibility,
real economic value at risk, challenge latency, the Teleporter transport, or the
real verifier. Fuji phase 2 (2026-10-23) re-deploys the registry, the vault and
the manager with a 2-of-3 Safe as \texttt{slashAuthority}; the original
deployment remains at \texttt{UnknownEpoch}.

A separate deployment on 2026-12-16 exercised the admission path end to end
\fref{docs/audit/fuji-20261216.md}. With the M4d development-key verifier and a
\texttt{MockBurnableERC20} token, the run posted epoch 0, admitted one validator
(\texttt{0xD347\dots 2F83}), and executed a 2-of-3 Safe slash; the negative
checks (unknown epoch, wrong norm, wrong validator, replay and double slash)
behaved as specified, and the full $10^{18}$ stake was debited and burned. The
run used the optional \texttt{M4D\_VALIDATOR} override: the 4{,}827-constraint
circuit and the tensor digest are unchanged, while the admission statement root
and proof are new. This is a single-validator integration demonstration, not a
production deployment: the verifier key is the deterministic development key,
the token has a public mint, no transport or ACP-99 module is exercised, and no
independent audit exists. The 2026-12-16 deployment is separate from the
2026-10-23 set, which remains untouched.
```

**Línea 1398 (reemplazo mínimo obligatorio; conservar M9a--M9c y la historia
phase-2 del párrafo).** Dos sustituciones exactas dentro del párrafo:

1) Sustituir:

```latex
The contract batch is tested offline, not fully exercised on-chain.
```

por:

```latex
The contract batch is tested offline and was exercised on Fuji with a
development key, not with a production verifier.
```

2) Sustituir:

```latex
and no admission has been certified on chain. A complete on-chain exercise of
the admission, slash, and ejection paths therefore remains open work; the
offline suite is the evidence for the contract logic in this paper.
```

por:

```latex
and no admission has been certified on that registry. On 2026-12-16 a separate
Fuji deployment admitted one validator, ran the negative checks and executed a
2-of-3 Safe slash with the development-key M4d verifier and a mock token
\fref{docs/audit/fuji-20261216.md}; that is a single-validator integration
demonstration, not a production deployment. The offline suite remains the
evidence for the contract logic; a production exercise with a ceremony key
remains open.
```

**Nota de coherencia:** la línea 1333 (“It is not reached yet: with no epoch
posted …”) se refiere al deployment de 2026-10-23; tras el run 2026-12-16 conviene
añadir una frase que distinga ese “no alcanzado” del run nuevo. La línea 1331
(phase 1) sigue siendo correcta para phase 1.

---

### 2.2 Foundry: 355/0/0 con RPC, 354/0/1 offline

**Fuente:** `docs/audit/evidence/2026-12-17-safefork-gap3.md`.
**Comandos (líneas 8-12):**

```bash
cd integrations/avalanche
FUJI_RPC_URL="$(cat ~/.config/avip/fuji_rpc.txt)" \
  forge test --match-path test/SafeFork.t.sol -vv
```

El valor del RPC no se publica. El test usa `vm.addr` con claves throwaway y un
fork descartable; no envía transacciones reales (líneas 14-15). El comando del
SafeForkTest sí está impreso; la salida de las 16 suites se reporta “con el mismo
RPC” (línea 32) sin reimprimir el comando completo. El comando implícito es
`FUJI_RPC_URL=... forge test`; no hay una línea committed con ese comando exacto.

**Salida exacta.**
SafeForkTest, líneas 20-22:

```text
Ran 1 test for test/SafeFork.t.sol:SafeForkTest
[PASS] test_safe_twoOfThree_executesAndOneSignatureIsNotEnough() (gas: 468956)
Suite result: ok. 1 passed; 0 failed; 0 skipped; finished in 2.16s
```

Suite completa con RPC, línea 35:

```text
Ran 16 test suites in 2.23s (6.89s CPU time): 355 tests passed, 0 failed, 0 skipped (355 total tests)
```

Sin RPC, línea 41:

```text
Ran 16 test suites in 1.94s (5.66s CPU time): 354 tests passed, 0 failed, 1 skipped (355 total tests)
```

Línea 26: `forge` 1.5.1-stable. Líneas 27-28 y 44: sin `FUJI_RPC_URL`,
`SafeForkTest.setUp()` hace `vm.skip(true)`; el único skip offline es
`SafeForkTest`. No es un fallo y no oculta un test rojo.

**Qué se puede afirmar.** La suite Foundry de `integrations/avalanche` tiene 16
suites: 355 passed / 0 failed / 0 skipped con un RPC de Fuji, y 354 / 0 / 1
offline. El test `SafeForkTest` deja de ser skip con RPC y prueba la política
2-de-3 (nonce 0→1 con dos firmas, sin avanzar con una). No se toca ningún
contrato, test ni archivo sellado; no hay tx nuevas.

**Qué NO se puede afirmar.** “355 tests pasan offline” (son 354 + 1 skip);
“la suite es determinista con RPC” (depende de un fork vivo y de un RPC local no
versionado); “el skip es un fallo”; “la suite completa está en el manifiesto de
38 scripts” (no lo está). La salida de 355 incluye el test de fork; no se puede
presentar como el resultado del CI offline.

**Texto propuesto (inglés).** Insertar dentro de una nueva
`\subsection{Contract and Formal Evidence}` antes de `\subsection{Stability of
Conclusions}` (línea 1307), o al final de Reproducibility:

```latex
\subsection{Contract and Formal Evidence}
\label{subsec:contract-evidence}

\textbf{Contract test suite.} The Foundry suite in \spath{integrations/avalanche}
contains 16 suites. With a Fuji RPC endpoint configured it reports 355 passed,
0 failed, 0 skipped; without the endpoint it reports 354 passed, 0 failed,
1 skipped. The single offline skip is \texttt{SafeForkTest}, which needs live
Fuji state and calls \texttt{vm.skip(true)} when \texttt{FUJI\_RPC\_URL} is
unset; the RPC run sends no transactions and uses throwaway keys. The counts are
recorded in \fref{docs/audit/evidence/2026-12-17-safefork-gap3.md}. The offline
profile is the reproducible one; the RPC count depends on the live fork and is
not part of the 38-script deterministic manifest.
```

---

### 2.3 Deep: 24/24 a 512×256, muestra 20/11

**Fuente:** `docs/audit/test-registry/TR-003.md`.
**Configuración (líneas 26-28):**

```toml
[profile.deep.invariant]
runs = 512
depth = 256
fail_on_revert = false
```

**Comandos (líneas 31-33 y 56-59):**

```bash
cd integrations/avalanche
FOUNDRY_PROFILE=deep forge test --match-path 'test/invariant/*'
FOUNDRY_PROFILE=deep forge test --match-path 'test/invariant/*' \
  --fuzz-seed 20261211 -vv
```

**Salida exacta.** Random, líneas 40-44:

```text
Ran 2 test suites in 142.07s
24 tests passed, 0 failed, 0 skipped
DEEP_EXIT=0
WALL_SECONDS=142
```

Seeded (seed `20261211`), líneas 62-66:

```text
Ran 2 test suites in 121.30s
24 tests passed, 0 failed, 0 skipped
DEEP2_EXIT=0
WALL_SECONDS=123
EFF lines: 151
```

Línea 49: `runs: 512, calls: 131072, reverts: 0` (por invariante).
Líneas 71-79: `afterInvariant` produce 151 líneas EFF, no 512 por invariante:
`7 actions × 20 invariant tables = 140` + `thirdPartyBurn × 11 Burn tables = 11`.
Por tanto la muestra es **N=20** (acciones comunes) y **N=11**
(`thirdPartyBurn`), no 512. Líneas 95-103: estimador ponderado
`Σlanded / Σcalled` con min/mediana/max empíricos; sin intervalo de confianza
porque las observaciones no son independientes.

**Qué se puede afirmar.** El perfil deep pasa 24/24 con la configuración
declarada; la corrida sembrada usa el seed `20261211`. El hook
`afterInvariant` no es por corrida y la medición de
acciones efectivas es una muestra de 20/11 observaciones, no un agregado sobre
las 512 corridas. La ratio `<0.3%` anterior está retirada (líneas 105-107).

**Qué NO se puede afirmar.** Que sea una prueba; que cubra 512 corridas
independientes; que la tasa efectiva agregada sea `<0.3%` o “80–100%”; que Halmos
se haya corrido sobre esta suite (línea 127); que un handler mejorado esté en este
PR (línea 128). Es fuzzing de paseos aleatorios acotados (línea 122).

**Texto propuesto (inglés; mismo bloque `Contract and Formal Evidence`):**

```latex
\textbf{Deep invariant profile.} The deep profile runs two suites (24 tests) at
\texttt{runs = 512} and \texttt{depth = 256}; all 24 pass, and each invariant
reports 512 runs and 131{,}072 calls with 0 reverts. The seeded run uses
\texttt{--fuzz-seed 20261211}. The measurement of effective actions is a sample
of the \texttt{afterInvariant} hook, $N = 20$ for the common actions and
$N = 11$ for \texttt{thirdPartyBurn}, not an aggregate over the 512 internal
runs; the earlier below-0.3\% figure is retracted. This is fuzzing evidence on
bounded random walks, not a proof. Source:
\fref{docs/audit/test-registry/TR-003.md}.
```

---

### 2.4 Halmos: estado actual inconcluso; resultado final pendiente

**Fuente committed:** `docs/audit/test-registry/TR-001.md` (v3, 188 líneas);
`TR-002.md`; `TR-003.md`.
**Estado a `45e1fde`:** TR-001 líneas 3-4: **inconclusive**; “The concrete test
passes, but it does not replay Halmos's path; the reachability of that branch was
never determined.”

**Comandos.** TR-001 no registra el comando Halmos exacto. Sí registra:
Halmos 0.3.3 sobre una **copia temporal** porque no soporta `vm.toString` en
`setUp()` (líneas 39-52); el wrapper externo `timeout(1)`; `HALMOS_EXIT=124`
(línea 59); y que el proceso lo terminó el wrapper, no Halmos reportando
agotamiento (líneas 62-64). La copia temporal reemplazó
`makeAddr(string.concat("actor", vm.toString(i)))` por
`address(uint160(0x1000 + i))`; el `setUp()` del repo no se modificó (líneas
42-52).

**Salida exacta (líneas 56-60):**

```text
Found potential path ... fail flag set ... msg='escrow does not cover stakeOf'
Checking path condition ... z3 ...
HALMOS_EXIT=124
```

Línea 62: “No `Counterexample` line was emitted.” Líneas 63-64: la honestidad es
**no concluido (corte externo)**: rama indecidida, ni contraejemplo concreto ni
violación probada.

El test concreto `test_backingHoldsAfterEveryAction()` (líneas 86-96) pasa; la
secuencia es `deposit → admit → payFee → slash → admit → withdraw`. Resultado,
líneas 142-153: 11 passed, 0 failed, 0 skipped. Gas no es parte de la conclusión
(línea 156). El test concreto **no** reproduce la rama de Halmos (líneas
160-169).

TR-002 líneas 4-5, 118: Halmos **no** se ha corrido sobre la suite parametrizada.
TR-003 línea 127: Halmos **no** se ha corrido contra el perfil deep.

**Bloque de orquestación (no usar como evidencia).** El plan
`docs/audit/evidence/2026-12-18-orchestration-plan.md:60` registra que “1
actor/prof. 2/loop 1 dio PASS (evidencia temporal, no guardada)” y que “5 actores
no cerraba con Z3/Yices”; “no es estado final”. No está committed como evidencia y
no se cita en el paper. El agente `halmos` está trabajando en
`docs/audit/evidence/2026-12-18-halmos.md` y puede actualizar TR-001; a la fecha de
este documento ese fichero **no existía** en el árbol. **Integrar después**: si el
resultado final es un PASS acotado, reemplazar el párrafo con el alcance exacto;
si sigue siendo timeout, mantener “undecided”. **Nunca llamar PASS a un timeout.**

**Qué se puede afirmar.** Halmos encontró una rama con el flag de fallo de la
aserción activa; la comprobación de la path condition quedó cortada por un
timeout externo (exit 124) y no se emitió contraejemplo; el test concreto de una
secuencia pasa; Halmos no se ha corrido sobre la suite parametrizada ni sobre el
perfil deep.

**Qué NO se puede afirmar.** “Halmos passed”, “verificado simbólicamente”, “la
rama es inalcanzable”, “no hay contraejemplo”, “8/9 invariantes pasan” (esa frase
de `docs/reviewer-packet.md:111` contradice TR-001 y no tiene evidencia
committed), “todos los invariantes están probados”, “Halmos cubre la suite
parametrizada”.

**Texto propuesto (inglés; placeholder de estado actual, a reemplazar si el
agente halmos cierra con alcance):**

```latex
\textbf{Symbolic verification.} Halmos 0.3.3 was run on a temporary copy of the
invariant suite because it does not support \texttt{vm.toString} in
\texttt{setUp}. It found a branch with the assertion fail flag for
\texttt{invariant\_everyValidatorIsBacked}; the path-condition check was cut off
by an external \texttt{timeout(1)} (exit 124), and no counterexample was
reported. The branch is undecided, not a proven violation, and Halmos has not
been run on the current parametrized suite. A concrete test of one explicit
transition sequence (\texttt{deposit} $\to$ \texttt{admit} $\to$
\texttt{payFee} $\to$ \texttt{slash} $\to$ \texttt{admit} $\to$
\texttt{withdraw}) passes, but it does not replay the Halmos branch. Sources:
\fref{docs/audit/test-registry/TR-001.md},
\fref{docs/audit/test-registry/TR-002.md},
\fref{docs/audit/test-registry/TR-003.md}.
```

---

### 2.5 Lean: 7 teoremas, build limpio, repo separado

**Fuente:** `~/Escritorio/diamond-lean` (repo separado; remoto
`https://github.com/ilichb/diamond-lean.git`, commit `0466da9`), `README.md`,
`PORTFOLIO.md`, `scripts/check.sh`, `lean-toolchain`.

**Comandos (README, sección Build; PORTFOLIO, sección Reproduce):**

```bash
git clone https://github.com/ilichb/diamond-lean
cd diamond-lean
lake exe cache get
lake build
./scripts/check.sh
```

**Salida registrada.** `README.md:31-32`:

```text
Verified 2026-12-10: Lean 4.37.0-rc2, Mathlib 4ff82958b7858075a295783dd7afde928a214438,
lake build completed successfully (18,415 jobs), and ./scripts/check.sh reported
OK: lake build clean; no sorry; axioms restricted to propext/Classical.choice/Quot.sound.
```

`docs/audit/evidence/2026-12-17-diamond-status.md:25` registra `./scripts/check.sh`
el 2026-12-17. `PORTFOLIO.md:8-18` lista los siete teoremas; `README.md:4-6` y
`PORTFOLIO.md:3-4` declaran el alcance: modelos algebraicos pequeños, no el
protocolo completo, el detector RMT, el circuito ni los contratos.

**Verificación hecha en esta sesión (solo lectura del repo Lean):**
`git remote -v` muestra `ilichb/diamond-lean`; `git status` limpio;
`grep -rhoE '^(public )?theorem ...' Diamond/*.lean` devuelve **7** nombres:
`afterSlash_le`, `hybridScore_bounded`, `hybridScore_le_one`,
`hybridScore_nonneg`, `penalizedReward_lt_reward`, `penalizedReward_nonneg`,
`slash_conserves`; `grep` de `sorry` en `Diamond/` no encuentra nada;
`lean-toolchain` = `leanprover/lean4:v4.37.0-rc2`. **No re-ejecuté `lake build`**
en esta sesión: el repo Lean está fuera del workspace escribible; la afirmación de
build limpio se apoya en el registro del README/status y en el script
`check.sh`, no en una corrida nueva. `PORTFOLIO.md:18-21` documenta los axiomas
aceptados (`propext`, `Classical.choice`, `Quot.sound`; `afterSlash_le` no tiene
ninguno).

**Qué se puede afirmar.** Son 7 teoremas en 3 modelos algebraicos (score híbrido
convexo acotado en [0,1], conservación del slash/resto, penalización de colusión
de juguete); el build registrado es limpio, sin `sorry`, con axiomas estándar; el
repo es separado y público.

**Qué NO se puede afirmar.** Que Lean formalice el protocolo, el detector RMT, el
circuito o los contratos; que sea una auditoría; que los parámetros del paper sean
óptimos; que el build esté re-corrido en esta sesión.

**Texto propuesto (inglés; mismo bloque o subsección propia):**

```latex
\textbf{Machine-checked algebraic models.} The separate public repository
\texttt{ilichb/diamond-lean} contains seven machine-checked theorems in Lean~4
(toolchain \texttt{4.37.0-rc2}) over three small models: a convex PoS/PoR hybrid
score bounded in $[0,1]$, conservation of a slash and its remainder, and a toy
collusion penalty. \texttt{lake build} completes cleanly, the check script
reports no \texttt{sorry}, and the theorems depend only on the standard axioms
\texttt{propext}, \texttt{Classical.choice} and \texttt{Quot.sound}. These are
algebraic models, not a formalization of the protocol, the RMT detector, the
circuit or the contracts. Source: \texttt{PORTFOLIO.md} and
\texttt{scripts/check.sh} in that repository.
```

---

### 2.6 AI-use disclosure

**Fuente:** `README.md:366-374`:

```text
## AI-use disclosure

This repository was developed with the assistance of AI tools (large language
models) for technical drafting, code generation and review, and analysis. The
author is responsible for the content and for verifying every claim; no
authorship is attributed to AI tools. Numerical results are reproducible from
the committed scripts and locks.

_Disclosure approved by Ilich Blanco, 2026-12-11._
```

**Comandos.** No hay comando; es una declaración aprobada. `requirements.lock`
existe (`verification/requirements.lock`), y el README cita “committed scripts and
locks”.

**Qué se puede afirmar.** El trabajo se desarrolló con asistencia de herramientas
de IA para redacción técnica, generación/revisión de código y análisis; el autor
es responsable del contenido y de verificar cada afirmación; no se atribuye
autoría a las herramientas; los resultados numéricos son reproducibles desde
scripts y locks committed. Aprobada el 2026-12-11. **No está en el paper.**

**Qué NO se puede afirmar.** Que la IA es autora; que la IA verificó todo; que la
disclosure exime al autor de responsabilidad. No convertirla en una afirmación de
calidad ni de auditoría.

**Texto propuesto (inglés; nueva `\subsection{AI-use Disclosure}` preferiblemente
al final de Reproducibility, antes de `\subsection{On-Chain Gas Costs}` línea
1270):**

```latex
\subsection{AI-use Disclosure}

This work was developed with the assistance of AI tools (large language
models) for technical drafting, code generation and review, and analysis. The
author is responsible for the content and for verifying every claim; no
authorship is attributed to AI tools. Numerical results are reproducible from
the committed scripts and locks. This disclosure was approved on 11 December
2026.
```

**Punteros de reproducibilidad (línea 119, tras la lista de `\item`).** Añadir:

```latex
The contract-test evidence is in \spath{docs/audit/test-registry/} and
\spath{docs/audit/evidence/}; the machine-checked algebraic models are in the
separate public repository \texttt{ilichb/diamond-lean}.
```

---

### 2.7 M4d / M4b: 4,827, 3.994, V3/M4d

**Fuente M4d:** `docs/audit/evidence/2026-12-17-m4d-constraints.md`.
**Fuente M4b/V3:** `docs/audit/evidence/2026-12-17-m4b-prove.md` y
`2026-12-17-m4b-prove.csv` + cinco `*.stderr.txt`.
**Fuente de conteos/etiquetas:** `src/zk/README.md:40-47`,
`src/zk/scripts/m4b_output.txt:11-24`, `docs/audit/p5-cover-numbers.md:7-15`.

#### M4d (circuito de admisión instalado)

**Comando (encabezado de la evidencia):**

```bash
src/zk/scripts/m4d_fixture.sh   # binario + forge fmt; stderr capturado
```

**Salida exacta (líneas 5-13):**

```text
fixture before: 172da317f2e95e315dc44472a640224da6b1a3d697cecd93e462a2440cf9a9e4
fixture after:  172da317f2e95e315dc44472a640224da6b1a3d697cecd93e462a2440cf9a9e4
fixture unchanged: True

  constraints              : 4827
  setup / prove            : 427.675191ms / 321.040224ms
```

**Verificación adicional en esta sesión:** `sha256sum
integrations/avalanche/test/fixtures/M4dGroth16Fixtures.sol` =
`172da317f2e95e315dc44472a640224da6b1a3d697cecd93e462a2440cf9a9e4`, igual al
“before/after” del fichero. El emisor imprime el coste en
`src/zk/src/m4d_fixture.rs:389` (`eprintln!("  constraints ...")`). El fichero
declara que es el circuito que instala el registry, **no** el V3 de 94,438
(línea 9). M4d tiene **4 entradas públicas**, `ic = 5`, profundidad 9
(`src/zk/README.md:46`) y proof **256 B on-chain** (`src/zk/README.md:47`). El run
Fuji 2026-12-16 usa este circuito (`docs/audit/fuji-20261216.md:8,40`).

**Provenance gap:** `tools/count_m4d_constraints.py` dice en su docstring
“PREPARED, NOT RUN” y su plantilla `2026-12-17-m4d-constraints-TEMPLATE.md` dice
“NOT RUN”; sin embargo el fichero de evidencia existe. El encabezado del fichero
cita `m4d_fixture.sh`, no el tool. Para el paper citar el artefacto y el comando
del encabezado; el lead debería reconciliar el docstring/plantilla antes de
v0.3.0. El setup/prove de 427.675/321.040 ms es una corrida del emisor, no
una medición repetida: no proponerlo como tiempo de M4d en el paper sin protocolo
de 5 corridas.

#### M4b/V3 (circuito anterior de norma global)

**Comando.** El encabezado de `2026-12-17-m4b-prove.md:3` dice:
`src/zk/target/release/m4b-report` (stdout/stderr separados), 5 corridas. El tool
que produjo el CSV/MD es `tools/measure_m4b_prove.py --runs 5`
(`docs/audit/p5-cover-numbers.md:34`; el tool hace `cargo build --release --bin
m4b-report` y ejecuta el binario 5 veces). El docstring del tool dice “PREPARED,
NOT RUN” y su plantilla dice “NOT RUN”; hay que reconciliarlo igual que en M4d.
La plantilla (`2026-12-17-m4b-prove-TEMPLATE.md:12`) reconoce que “3.9 s” era
una observación de stderr en `src/zk/README.md:43`, no una constante reproducible.

**Salida exacta (md líneas 5-7 y 81-86):**

```text
prove:  median 3.994 s, range 3.775–4.009 s
setup:  median 6.411 s
verify: median 1.264 ms

run 1: 3.775s
run 2: 3.994s
run 3: 3.993s
run 4: 4.001s
run 5: 4.009s
```

Mediana verificada: valores ordenados [3.775, 3.993, 3.994, 4.001, 4.009] →
3.994. Rango 3.775–4.009. Entorno (md líneas 11-76): Intel Core i5-8500 (6 CPU),
15 GiB RAM, Linux Mint 21.3, kernel 5.15.0-204, rustc/cargo 1.94.1, HEAD
`58348c5`. **No es parte de la tabla pinneada** (md línea 3); el tiempo es
load-dependent.

`src/zk/scripts/m4b_output.txt:11` da `constraints : 94438`; líneas 23-24 dan
`128 bytes` comprimido y `256 bytes` on-chain. **Ese fichero no contiene el
tiempo**: la línea 591 del paper lo cita por error. El 3.9 s está en
`src/zk/README.md:43` como observación de stderr.

**Qué se puede afirmar.** V3/M4b tiene 94,438 restricciones, proof de 128 B
comprimido (256 B on-chain); cinco corridas del prover V3/M4b dieron mediana
3.994 s, rango 3.775–4.009 s, en el entorno descrito; M4d es el circuito de
admisión que instala el registry y tiene 4,827 restricciones. Las dos claves y los
dos circuitos no son intercambiables.

**Qué NO se puede afirmar.** Que 94,438 / 3.994 sean de M4d; que 4,827 sea V3;
que 3.9 s sea la mediana o una constante; que el tiempo esté en
`m4b_output.txt`; que M4b/V3 esté instalado; que 286,144 gas sea el camino M4d;
que el tiempo sea determinista. Tampoco usar 306,275/247,233 (nota antigua
`docs/audit/audit-2026-10-20-in-progress.md:119`) como el gas instalado actual:
el test comprometido da 306,253 frío / 247,211 caliente / 234,284 verifier-only
(`docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md:59`).

**Texto propuesto (inglés) — etiquetas y frases exactas:**

1) Línea 465, insertar tras “The delivered circuit (M4d)”:

```latex
The delivered circuit (M4d), with 4{,}827 constraints and four public inputs,
```

2) Línea 537, reemplazar la última frase:

```latex
The measured V3 circuit is 94{,}438 constraints, proves in a median of 3.994~s
over five runs (range 3.775--4.009~s), and uses a 128-byte proof (256 bytes
on-chain); it is the earlier design. The circuit the registry installs is M4d,
with 4{,}827 constraints; the two counts and the two keys are not interchangeable.
```

3) Línea 551, reemplazar “proves in 3.9~s” por “proves in a median of 3.994~s
over five runs (range 3.775--4.009~s)”.

4) Línea 555, reemplazar “3.9~s proving” por “a median 3.994~s proving over five
runs (range 3.775--4.009~s)” y añadir, tras “the figures priced here are V3's”:
“The circuit the registry installs is M4d, with 4{,}827 constraints.”

5) Línea 559, reemplazar:

```latex
Recursion is not required for a 94k-constraint circuit, and the earlier draft's
claim that it was ``not optional'' is withdrawn.
```

por:

```latex
Recursion is not required for the delivered 4{,}827-constraint M4d circuit (or
for the 94{,}438-constraint V3 circuit), and the earlier draft's claim that it
was ``not optional'' is withdrawn.
```

y reemplazar “The protocol adopts V3 with direct Groth16” por:

```latex
The protocol adopts the M4d admission circuit with direct Groth16; the V3
figures in this subsection are retained for comparison.
```

6) Línea 591, reemplazar la frase de provenance:

```latex
The V3 circuit and proof size are measured in
\spath{src/zk/scripts/m4b_output.txt}: 94{,}438 constraints and 128 bytes
compressed (256 bytes on-chain). Its proving time is measured separately over
five runs on an Intel Core i5-8500 / 15~GiB / Linux Mint 21.3 host: median
3.994~s, range 3.775--4.009~s
\fref{docs/audit/evidence/2026-12-17-m4b-prove.md}; the time is load-dependent
and is not part of the pinned table.
```

7) Línea 612, fila de la tabla `tab:sec4-summary`:

```latex
V3 (global norm): 94{,}438 constraints, median 3.994~s over 5 runs
(range 3.775--4.009), 128 B & Measured &
\spath{src/zk/scripts/m4b_output.txt},
\spath{docs/audit/evidence/2026-12-17-m4b-prove.md} \\
M4d (installed admission): 4{,}827 constraints, four public inputs, 256 B proof
& Measured & \spath{docs/audit/evidence/2026-12-17-m4d-constraints.md} \\
```

8) Línea 1351, fila de `tab:sec9-summary`:

```latex
V3 (global norm): 94{,}438 constraints, median 3.994~s (5 runs,
3.775--4.009) & Measured &
\spath{src/zk/scripts/m4b_output.txt},
\spath{docs/audit/evidence/2026-12-17-m4b-prove.md} \\
M4d (installed admission): 4{,}827 constraints, four public inputs, 256 B proof
& Measured & \spath{docs/audit/evidence/2026-12-17-m4d-constraints.md} \\
```

9) Línea 1557, fila de componentes:

```latex
ZK threshold proof & M4d installed (4{,}827 constraints); V3 (94{,}438)
measured; dev-key verifier, one admission/slash on Fuji; no ceremony key &
\spath{src/zk/}, \spath{docs/audit/fuji-20261216.md} \\
```

10) Línea 1500 y 1505 (conclusión): reemplazar “delivered V3 circuit” por “the
delivered M4d admission circuit (4{,}827 constraints)” (1500) y reescribir el
bullet 1505:

```latex
\item \textbf{Zero-knowledge threshold proof} (Section~\ref{sec:zk}). The
original circuit specification is unsound. The delivered admission circuit is
M4d, with 4{,}827 constraints; it proves a per-validator Poseidon leaf. The
earlier V3 circuit (94{,}438 constraints, median 3.994~s proving over five runs,
range 3.775--4.009~s, 128-byte proof) certifies the global floor norm and is
retained for comparison. Recursion is not used; it is retained only as a
deferred benchmark. The EVM precompile costs are measured locally and match the
EIP-1108 revision of EIP-196/197 exactly.
```

11) Línea 1571: reemplazar “The V3 circuit is measured and a development-key
verifier runs on the testnet…” por:

```latex
The V3 and M4d circuits are measured, a development-key M4d verifier admitted
one validator and executed one slash on a separate Fuji testnet deployment, and
no ceremony key is deployed; the recursive option is deferred.
```

**Tabla de etiquetas (para no mezclar):**

| Dato | Circuito / llave | Fuente |
|---|---|---|
| 94,438 constraints | V3 (M4b), **no instalado** | `src/zk/scripts/m4b_output.txt:11` |
| 3.994 s mediana (rango 3.775–4.009, 5 corridas) | V3 (M4b) | `docs/audit/evidence/2026-12-17-m4b-prove.md:5` |
| 128 B comprimido / 256 B on-chain | V3 (M4b) | `src/zk/scripts/m4b_output.txt:23-24` |
| 4,827 constraints | M4d, **instalado** | `docs/audit/evidence/2026-12-17-m4d-constraints.md:3,12` |
| 4 public inputs, `ic = 5`, depth 9 | M4d | `src/zk/README.md:46` |
| 256 B proof on-chain | M4d | `src/zk/README.md:47` |
| 286,144 gas frío | V3, llave de 3 inputs **no instalable** | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md:8,18` |
| 223,403 gas caliente | V3 | `docs/paper/main.tex:559,1292` |
| 306,253 gas frío / 247,211 caliente | M4d, llave instalada | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md:59-60` |

---

## 3. Las cuatro correcciones de evidencia (texto exacto)

Las cuatro discrepancias P5 del `claim-registry.csv` son las filas **id=43,
id=711, id=902, id=1431** (mapeo a líneas del paper: 224, 377, 612, 1351). El
registro se regenera después; **no lo edité**.

### C1. 26.6 → 26.55 (línea 224; `claim-registry` id 43)

**Fuente:** `verification/baseline_verified/dt_convergence_output.txt:22,26`:

```text
  MFPT exacto (referencia): 443.7374
   0.02000     100000     0.9480     561.5454    +0.2655
```

**Cálculo de comprobación:** `(561.5454 - 443.7374) / 443.7374 = 0.265490...` →
**26.5490%**, que a dos decimales es **26.55%**. `0.2655 × 100 = 26.55`. El paper
ponía `26.6`, que es el redondeo a un decimal; el token de 4 decimales no lo
determina. La corrección de precisión es 26.55.

**Reemplazo exacto (línea 224):**

```latex
0.02   & 12.3115 (+9.7\%)  & 561.55 (+26.55\%) \\
```

**Nota:** el resto de celdas de la tabla usan un decimal (9.7, 4.9, 13.5…);
`26.55` rompe esa convención pero fija el valor a la salida. Alternativa
consistente: `26.5` a un decimal; **no** `26.6`. La instrucción del hilo es
`26.55`.

### C2. 4.8e-16 → <1e-14 (líneas 377 y 389; `claim-registry` id 711)

**Fuente:** `verification/baseline_verified/tucker_analysis_output.txt:26,45`:

```text
low_rank_clean            73.0680          0.0000      0.0000%
  1. HOSVD verified: rel error < 1e-14 for clean low-rank tensor
```

La salida **no imprime** `4.8e-16`; imprime la cota `<1e-14` y `0.0000%`. No se
puede reconstruir un valor puntual.

**Reemplazo exacto (línea 377, tabla):**

```latex
Clean low-rank & 73.068 & 0.000 & $< 10^{-14}$ \\
```

**Reemplazo exacto (línea 389, prosa):**

```latex
First, the HOSVD implementation is exact: the clean low-rank tensor is
reconstructed to machine precision (relative error $< 10^{-14}$). This verifies
the decomposition itself.
```

### C3. 3.9 → 3.994 mediana / rango (ocho apariciones: 43, 537, 551, 555, 591, 612, 1351, 1505; `claim-registry` id 902 y 1431)

**Fuente:** `docs/audit/evidence/2026-12-17-m4b-prove.md:3,5,82-86`; entorno en
líneas 11-76. El `claim-registry` solo marca 902 (línea 612) y 1431 (línea 1351),
pero **las ocho** apariciones dicen 3.9 s.

**Frase canónica para las ocho:**

```latex
median 3.994~s over five runs (range 3.775--4.009~s)
```

**Reemplazos exactos:**

- **43 (abstract):** reemplazar la frase completa por:

```latex
The zero-knowledge threshold proof is analysed: the original circuit is shown
unsound, the delivered admission circuit (M4d, 4{,}827 constraints) is measured
in the repository, and the earlier V3 circuit (94{,}438 constraints, median
3.994~s proving over five runs, range 3.775--4.009~s, 128-byte proof) is
retained for comparison; the on-chain verifier is not deployed with a ceremony
key, although a development-key M4d verifier is installed on a separate Fuji
testnet deployment where one validator was admitted and a 2-of-3 Safe slash was
executed; EVM precompile costs are measured locally with Foundry.
```
- **537:** ver §2.7 punto 2.
- **551:** “the measured V3 Poseidon-sponge circuit is 94{,}438 constraints and
  proves in a median of 3.994~s over five runs (range 3.775--4.009~s)”.
- **555:** “a median 3.994~s proving over five runs (range 3.775--4.009~s)”.
- **591:** ver §2.7 punto 6.
- **612:** ver §2.7 punto 7.
- **1351:** ver §2.7 punto 8.
- **1505:** ver §2.7 punto 10.

**No usar:** “3.9 s” como mediana; “3.9 s” citando `m4b_output.txt`; “3.9 s”
como constante; “3.9 s” de M4d. El 3.9 s existe en `src/zk/README.md:43` como
observación de stderr y cae dentro del rango 3.775–4.009, pero no es la mediana.

### C4. 4,827 M4d (no estaba en el paper; añadir en 465, 537, 555, 612, 1351, 1505, 1557)

**Fuente:** `docs/audit/evidence/2026-12-17-m4d-constraints.md:3,9,12`; fixture
sha256 `172da317...`; `src/zk/README.md:46-47`.

**Frase canónica:**

```latex
The circuit the registry installs is M4d, with 4{,}827 constraints and four
public inputs.
```

**Ubicaciones exactas:** §2.7 puntos 1 (465), 2 (537), 4 (555), 7 (612), 8
(1351), 9 (1557), 10 (1505). **No** añadir M4d como una quinta fila de
`tab:design-gas` sin ajustar “Four designs are considered, three of which are
sound” (línea 500); si se añade, cambiar esa frase y el conteo. Recomendación:
dejar la tabla de diseños como está y poner 4,827 en prosa + filas de resumen.

---

## 4. Resolución de etiquetas V3/M4d (bloqueo editorial)

El paper ya dice en 465 que el circuito entregado es M4d y en 467/555 que V3 no
es el statement admitido; pero **cinco sitios siguen llamando “delivered” a V3** y
seis decisiones dependen de ello. Lista exacta:

| Línea | Texto actual | Problema | Reemplazo propuesto |
|---:|---|---|---|
| 43 | “the delivered V3/Groth16 circuit … 94,438 … 3.9 s” | V3 ya no es el entregado; 3.9 no es mediana | ver §3 C3 (43) |
| 93 | “the delivered repair is a V3 Poseidon-sponge circuit” | M4d es el entregado | “the delivered admission circuit is M4d (4{,}827 constraints), and the earlier V3 Poseidon-sponge circuit (94{,}438 constraints) is measured for comparison.” |
| 537 | “it is the delivered design” | V3 no es el instalado | ver §2.7 punto 2 |
| 559 | “The protocol adopts V3 with direct Groth16” | contradice 465/467/555 | “The protocol adopts the M4d admission circuit with direct Groth16; the V3 figures in this subsection are retained for comparison.” |
| 1500 | “the delivered V3 circuit is measured” | V3 no es el entregado | “the delivered M4d admission circuit is measured (4{,}827 constraints), with the earlier V3 circuit retained for comparison” |
| 1505 | “The delivered V3 circuit … certifies the floor norm” | M4d prueba leaf por validador; V3 es la norma global | ver §2.7 punto 10 |

**No cambiar** 532, 555, 612, 1351 para convertir V3 en M4d: V3 debe seguir
etiquetado como V3 (global norm). Lo que se añade es la fila/frase de M4d. La
frase “The protocol adopts V3” de 559 es la única que afirma adopción; el resto
son “delivered”, que también hay que corregir.

---

## 5. Claims que NO deben entrar sin más evidencia

| Claim | Por qué no | Fuente que lo contradice o limita |
|---|---|---|
| “Halmos passed”, “symbolically verified”, “all invariants proven” | TR-001 inconcluso: rama con `fail flag`, path condition cortada por timeout externo; no es violación probada | TR-001:3-4,54-65,160-169 |
| “8/9 invariantes pasan” | Frase stale de reviewer-packet; contradice TR-001 y no tiene evidencia committed | `docs/reviewer-packet.md:111` vs TR-001 |
| “Halmos cubre la suite parametrizada / deep” | TR-002 y TR-003 dicen que no se corrió | TR-002:4-5,118; TR-003:127 |
| “Deep <0.3% de acciones efectivas” o “80–100% agregado” | Mezcla de unidades retirada; muestra 20/11, no agregado de 512 | TR-003:83-107 |
| “Deep es una prueba” o “cubre 512 corridas” | Fuzzing de paseos acotados; `afterInvariant` no es por corrida | TR-003:69-79,120-127 |
| “Lean formaliza el protocolo / RMT / circuito / contratos” | Modelos algebraicos pequeños en repo separado | README Lean:3-6; PORTFOLIO:3-4 |
| “Fuji es mainnet / producción / ceremonia / stake real / multi-validador / transporte / ACP-99 / auditado” | Dev key, mock token, 1 validador, sin transporte/ACP-99/mainnet/auditoría | `fuji-20261216.md:122-129` |
| “El registry phase-2 (2026-10-23) ya tiene epoch” | El run 2026-12-16 es una deployment separada; phase-2 sigue `UnknownEpoch` | fuji:11-13; README:241; paper:1333 |
| “355 tests pasan offline” | Offline es 354 passed, 1 skipped | `safefork-gap3.md:41` |
| “El skip offline es un fallo” / “toda la suite está verde en CI” | El skip es `SafeForkTest` documentado y justificado | safefork:27-28,44 |
| “La suite RPC es determinista / está en el manifiesto de 38 scripts” | Depende de un fork vivo y RPC local no versionado | safefork:14-15,46-52 |
| “3.9 s es la mediana / es de M4d / está en `m4b_output.txt`” | 3.9 es observación suelta; mediana 3.994 es V3; `m4b_output` no tiene tiempo | m4b-prove:3,5; README zk:43; m4b_output:11-24 |
| “94,438 es M4d / el circuito instalado es V3” | 94,438 es V3/M4b; M4d es 4,827 | m4d:9; zk README:40,46 |
| “286,144 gas es el camino M4d instalado” | 286,144 es V3 (3 inputs), no instalable | gas README:8,18; m4d:9 |
| “306,275/247,233 son el gas instalado actual” | Nota antigua; el test comprometido da 306,253/247,211 | audit note:119; gas README:59 |
| “26.6%” / “4.8e-16” | La salida da 26.55% y la cota <1e-14 | dt:26; tucker:45 |
| “El run Fuji se reproduce con un comando committed” | No hay transcript de comandos; solo tx hashes/lecturas | fuji:1-131 |
| “El run Fuji usó el fixture por defecto” | Usó override `M4D_VALIDATOR`; statement root/proof nuevos; auditoría del override pendiente | fuji:37-41; status:48-49 |
| “160 wei/gas es del run 2026-12-16” | El 160 wei está en recibos 2026-10-23; el run nuevo no lo documenta | `scripts/fuji_20261023/`; fuji:1-131 |
| “Las herramientas de IA son autoras” | El README dice expresamente lo contrario | README:368-374 |
| “Auditoría externa” | No se ha hecho | status:55-56; paper:1564 |

---

## 6. Huecos que impiden afirmar algo hoy

1. **Halmos final.** No existe `docs/audit/evidence/2026-12-18-halmos.md` a
   `45e1fde` (comprobado al preparar este documento). El agente `halmos` lo está
   produciendo; TR-001 puede actualizarse. Hasta entonces, el único estado
   committed es **inconcluso** (TR-001). No usar el “1 actor/prof. 2/loop 1 PASS”
   del plan de orquestación (`2026-12-18-orchestration-plan.md:60`): no tiene
   evidencia guardada. El texto de §2.4 es un **placeholder** que se reemplaza si
   halmos cierra; si sigue timeout, queda.
2. **Fuji sin transcript de comandos.** El fichero da tx hashes y lecturas de
   estado, no el comando. No se puede afirmar reproducibilidad por comando. La
   verificación en cadena no la hice en esta sesión (sin RPC); leí el fichero
   committed. El override `M4D_VALIDATOR` tiene auditoría de cierre pendiente
   (status:48-49). Un solo validador, una admisión, un slash; no población ni
   liveness/performance. El run nuevo no documenta gas de deployment ni
   `effectiveGasPrice`.
3. **Foundry con RPC.** El conteo 355/0/0 depende de un fork vivo; el comando de
   la suite completa no está reimpreso en la evidencia; el perfil offline es
   354/0/1. No presentar el RPC como determinista ni como parte de los 38 scripts.
4. **Deep.** La medición de acciones efectivas es muestra N=20/11, no agregado;
   no hay intervalo; `afterInvariant` no es per-run. Halmos no se corrió sobre la
   suite. No es prueba.
5. **Lean.** El build limpio está registrado (README 2026-12-10; status
   `./scripts/check.sh` 2026-12-17), pero **no lo re-ejecuté** en esta sesión: el
   repo Lean está fuera del workspace escribible. Verifiqué 7 nombres de teorema,
   ausencia de `sorry`, remoto y `lean-toolchain`. No hay formalización del
   protocolo.
6. **M4b/M4d: comandos y docstrings.** Los tools `tools/measure_m4b_prove.py` y
   `tools/count_m4d_constraints.py` dicen “PREPARED, NOT RUN” y sus plantillas
   dicen “NOT RUN”, aunque los ficheros de evidencia existen con fechas
   2026-12-17. El encabezado de M4b cita el binario `m4b-report`; M4d cita
   `m4d_fixture.sh`. Reconciliar antes de v0.3.0 para que el comando citado sea el
   que realmente produjo el artefacto. No inventar un comando intermedio.
7. **Timing M4b no pinneado.** Cinco corridas en una máquina, load-dependent, sin
   intervalo; no está en el manifiesto de 38 salidas. El paper puede citarlo como
   `Measured` con entorno/rango, no como constante. El setup/prove del emisor M4d
   es una corrida, no un protocolo repetido; no usarlo como tiempo M4d del paper.
8. **Registro de claims.** Las cuatro filas (43, 711, 902, 1431) y las nuevas
   cifras 4,827/3.994/26.55/<1e-14 necesitan regeneración del registro; el
   `dgate numbers` y el ancla quedan para el hilo principal. No toqué el registro.
9. **F-log.** No se propone cambiar el conteo de 22 entradas; las cuatro
   correcciones son de evidencia/paper. El F-log no se editó. Las notas
   `docs/paper/releases/` y el reviewer-packet siguen con 3.9 s / 354 / “Halmos
   8/9”; actualizarlos después de la edición del paper (no son el paper).
10. **Textos stale en README y reviewer-packet.** `README.md:84` sigue diciendo “3.9 s”; tras v0.3.0
    debe alinearse con 3.994. `docs/reviewer-packet.md:111` (“Halmos 8/9”) debe
    corregirse o retirarse; contradice TR-001.
11. **Fecha del paper.** `main.tex:33` dice “October 2026”. Si se incorpora
    evidencia del 2026-12-17 y la disclosure aprobada el 2026-12-11, actualizar a
    diciembre de 2026 (decisión de release).
12. **R1CS / fixture override / ORCH-001.** No están resueltos a `45e1fde`
    (status:46-51). No son inputs de este documento; no afirmar nada nuevo sobre
    ellos. `feat/r1cs-freeze` sin fusionar; el override del fixture sin auditoría
    de cierre; ORCH-001/limitaciones token/sink sin disposición final.
13. **Gas 160 wei.** Procede de recibos 2026-10-23 (phase 2); el run 2026-12-16
    no lo documenta. No atribuir 160 wei al run nuevo. La tabla `tab:fuji-gas` es
    del 2026-10-18 (phase 1); no hay gas de deployment del run nuevo en la
    evidencia.

---

## 7. Verificación cifra por cifra (archivo:línea)

| Cifra / hecho | Valor | Fuente committed |
|---|---|---|
| Fuji chain | 43113 | `docs/audit/fuji-20261216.md:4` |
| Fuji dev key / mock token / 1 validador / no producción | — | `fuji-20261216.md:122-129` |
| Fuji epoch | 0 | `fuji-20261216.md:50` |
| Fuji `verifyThreshold` | `true` | `fuji-20261216.md:54-55` |
| Fuji stake / burned | 1e18 | `fuji-20261216.md:69-73,109-118` |
| Fuji circuit | 4,827 | `fuji-20261216.md:40` |
| Foundry RPC suite | 355/0/0, 16 suites | `2026-12-17-safefork-gap3.md:35` |
| Foundry offline suite | 354/0/1, 16 suites | `2026-12-17-safefork-gap3.md:41` |
| SafeForkTest | 1 passed, gas 468956, 2.16 s | `2026-12-17-safefork-gap3.md:20-22` |
| Foundry skip | `SafeForkTest` sin RPC | `2026-12-17-safefork-gap3.md:27-28,44` |
| Deep config | 512 × 256 | `docs/audit/test-registry/TR-003.md:26-28` |
| Deep tests | 24/24, 2 suites | `TR-003.md:39-44,62-63` |
| Deep seeded | `20261211`, 121.30 s | `TR-003.md:54-66` |
| Deep calls | 512 runs, 131072 calls, 0 reverts | `TR-003.md:49` |
| Deep EFF | 151 = 7×20 + 11 | `TR-003.md:66-74` |
| Deep N | 20 común, 11 thirdPartyBurn | `TR-003.md:77-103` |
| Deep <0.3% | retirado | `TR-003.md:105-107` |
| Halmos | inconcluso, `HALMOS_EXIT=124` | `docs/audit/test-registry/TR-001.md:3-4,54-65` |
| Halmos no corrido en suite | sí | `TR-002.md:118`; `TR-003.md:127` |
| Halmos test concreto | 11 passed | `TR-001.md:142-153` |
| Lean teoremas | 7 | `~/Escritorio/diamond-lean/PORTFOLIO.md:8-18` |
| Lean toolchain | `4.37.0-rc2` | `~/Escritorio/diamond-lean/lean-toolchain`; README:31 |
| Lean build | 18,415 jobs, limpio (registrado) | `~/Escritorio/diamond-lean/README.md:31-32` |
| Lean repo | `ilichb/diamond-lean` | `git remote -v`; `docs/reviewer-packet.md:37` |
| AI disclosure | aprobada 2026-12-11 | `README.md:366-374` |
| M4d constraints | 4,827 | `2026-12-17-m4d-constraints.md:3,12` |
| M4d fixture sha256 | `172da317...` | `2026-12-17-m4d-constraints.md:5-7`; `sha256sum` |
| M4d inputs | 4, `ic = 5`, depth 9 | `src/zk/README.md:46` |
| M4d proof | 256 B on-chain | `src/zk/README.md:47` |
| V3 constraints | 94,438 | `src/zk/scripts/m4b_output.txt:11` |
| V3 proof | 128 B compressed / 256 B on-chain | `m4b_output.txt:23-24` |
| V3 prove | mediana 3.994 s, rango 3.775–4.009, 5 runs | `2026-12-17-m4b-prove.md:5,81-86` |
| V3 setup / verify | 6.411 s / 1.264 ms median | `2026-12-17-m4b-prove.md:6-7` |
| V3 environment | i5-8500, 15 GiB, Mint 21.3, rustc 1.94.1 | `2026-12-17-m4b-prove.md:21-75` |
| V3 gas cold | 286,144 | `docs/audit/evidence/2026-10-28-v3-vs-m4d-gas/README.md:8,18` |
| M4d gas cold/warm | 306,253 / 247,211 | `.../2026-10-28-v3-vs-m4d-gas/README.md:59-60` |
| 26.6/26.55 | 26.549% (26.55 a 2 dp) | `verification/baseline_verified/dt_convergence_output.txt:22,26` |
| 4.8e-16 | cota `<1e-14`; tabla 0.0000% | `verification/baseline_verified/tucker_analysis_output.txt:26,45` |

---

## 8. Integración pendiente (Halmos) — leer antes de aplicar

- **Ahora (commit `45e1fde`):** TR-001 es **inconcluso**. El texto de §2.4 refleja
  ese estado. No hay PASS committed.
- **En paralelo:** el agente `halmos` puede actualizar
  `docs/audit/test-registry/TR-001.md` y crear
  `docs/audit/evidence/2026-12-18-halmos.md`. A la fecha de este documento ese
  fichero no existía; en su workspace había logs parciales (`halmos-1actor`,
  `halmos-5actor`), no la evidencia final. **No integré** ningún resultado suyo.
- **Al integrar:**
  - Si el resultado final es un **PASS acotado** (p. ej. 1 actor o 5 actores,
    con alcance y comando), reemplazar el párrafo de Halmos por el alcance
    exacto, con el comando y la salida; mantener la distinción entre la rama
    simbólica y el test concreto; no decir “prueba completa” si es acotado.
  - Si sigue **timeout/undecided**, dejar el texto de §2.4 tal cual.
  - **Nunca** escribir “PASS” para un `timeout`; **nunca** usar el “1
    actor/prof. 2/loop 1” no guardado del plan de orquestación.
  - Actualizar la fila de Halmos en `tab:sec9-summary` (si se añade) con el
    estado final.
- El resto de bloques de este documento **no depende** del resultado de Halmos.

---

## 9. Comandos de comprobación usados (solo lectura)

Desde el repo real (o el clon):

```bash
# Fuji y registro
sed -n '1,131p' docs/audit/fuji-20261216.md

# Foundry
sed -n '1,52p' docs/audit/evidence/2026-12-17-safefork-gap3.md

# Deep y Halmos
sed -n '1,138p' docs/audit/test-registry/TR-003.md
sed -n '1,188p' docs/audit/test-registry/TR-001.md

# M4d / M4b
cat docs/audit/evidence/2026-12-17-m4d-constraints.md
cat docs/audit/evidence/2026-12-17-m4b-prove.md
cat docs/audit/evidence/2026-12-17-m4b-prove.csv
sha256sum integrations/avalanche/test/fixtures/M4dGroth16Fixtures.sol

# Correcciones
sed -n '22,26p' verification/baseline_verified/dt_convergence_output.txt
sed -n '26,45p' verification/baseline_verified/tucker_analysis_output.txt

# Lean (solo lectura; el repo está separado)
git -C ~/Escritorio/diamond-lean remote -v
git -C ~/Escritorio/diamond-lean status --short
grep -rhoE '^(public )?theorem [A-Za-z0-9_.]+' ~/Escritorio/diamond-lean/Diamond/*.lean | sort -u
grep -RIn --include='*.lean' --exclude-dir=.lake --exclude-dir=lake-packages '\bsorry\b' ~/Escritorio/diamond-lean/Diamond
```

**Lo que no se re-ejecutó en esta sesión:** `forge test` (RPC/offline), el perfil
deep, Halmos, `lake build`/`check.sh`, la generación M4d/M4b, la suite Python, ni
lecturas de cadena de Fuji. Las cifras se verificaron contra los ficheros
committed citados y, donde se indica, con cálculo/`sha256sum`/`grep` local.

---

## 10. Nota final de alcance

Este documento es **solo un insumo editorial**. No edita `main.tex`, no
regenera `claim-registry.csv`, no toca el F-log, no re-ancla y no hace push. Las
cuatro correcciones y las etiquetas V3/M4d quedan listas para aplicar en la
edición única; la integración de Halmos se hace cuando el agente `halmos` cierre.
