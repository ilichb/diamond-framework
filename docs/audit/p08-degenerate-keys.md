# P-08 — claves degeneradas en `Groth16Verifier`

Estado: **análisis cerrado y corrección aplicada en el árbol el 2026-11-02**
(`P-08` salió de `T1-M1` por decisión 7 de `team1-reserved-work.md` §6). Lo que
queda no es la corrección: es el **re-anclaje**, que entra en el re-anclaje único
y no antes del merge de `v0.2.3`. Este documento mide la clase entera de claves
degeneradas, propone el arreglo mínimo, y §4.1 registra qué se aplicó y qué se
midió después.

Lo que este documento **no** es: no es un arreglo aplicado, no es una afirmación
de que el verifier sea el problema de seguridad del sistema (no lo es: el
problema es que una clave mala se instale, y quién puede instalarla), y no
sustituye a la ceremonia de §5.

## 1. Lo que el contrato comprueba, y el comentario que se equivoca

El constructor acepta una clave si `_wellFormed` la acepta. `_wellFormed` mete
los puntos de la clave en pares y se los pasa a la precompila `0x08`: la pregunta
que hace es **«¿está cada punto en la curva?»**, y la contesta el propio
precompilado, que rechaza un punto fuera de curva o una coordenada no canónica.

Lo que no puede ver es lo que `Bn254.pushPair` hace antes de escribir el par:

```solidity
if (isInfinity(g1)) return n;                      // Bn254.sol
if (isInfinity(g2[0]) || isInfinity(g2[1])) return n;
```

Un par con un punto en el infinito **se descarta, no se comprueba**. Es correcto
para el emparejamiento (`e(O, Q) = e(P, O) = 1`) y es exactamente lo que deja
pasar la clave degenerada: el infinito es el único valor que atraviesa
`_wellFormed` sin ser mirado, y es el valor que hace que `verify` conteste `true`
para todo.

De ahí que el comentario de `verify` sea falso:

```solidity
// Not reachable with a key that passed the constructor (an on-curve
// alpha1 cannot be (0, 0)), but stated rather than left as a silent
// fallthrough.
if (n == 0) return true;
```

`alpha1 = (0, 0)` **sí** pasa el constructor, porque su par (`alpha1`, `beta2`)
se descarta entero. La premisa del comentario es la que falla, y con ella la
conclusión. Cualquier corrección tiene que reescribir ese comentario: dejarlo
sería dejar escrita una garantía que el código no da.

## 2. La ecuación, y qué claves la satisfacen para todo statement

Sea `s(·)` el escalar en G1 de un punto y `t(·)` el escalar en G2, con
`e(u·G1, w·G2) = e(G1, G2)^{u·w}`. La ecuación de `verify` es

```
-s(a)·t(b) + a'·b' + s(vk_x)·g' + s(c)·d' ≡ 0    (mod r)
vk_x = ic[0] + Σ_i x_i · ic[i+1]
```

para la clave instalada `(α = a'·G1, β = b'·G2, γ = g'·G2, δ = d'·G2, ic)`, la
prueba `(A, B, C)` y el statement `x`. La clave se fija en el despliegue; la
prueba y el statement los elige quien llama.

**Definición.** Una clave es *degenerada* si esa ecuación vale, para todo `x`
admisible, con alguna prueba.

`B = O, C = O` es siempre una prueba disponible (`pushPair` descarta esos pares y
la precompila no llega a verlos), así que la degeneración se reduce a

```
a'·b' + s(vk_x)·g' = 0      para todo x admisible.
```

Y hay exactamente dos formas de que eso ocurra:

1. **`g' = 0` y `a'·b' = 0`**: `gamma2` es el infinito **y** `alpha1` o `beta2`
   lo es. Entonces `e(α,β) = 1` y `e(vk_x,γ) = 1` sin que `x` aparezca: `verify`
   contesta `true` por su rama `n == 0`.
2. **`s(vk_x)` no depende de `x`** (todas las entradas `ic[i], i >= 1`, son el
   infinito: **ningún word del statement está atado**) **y** `a'·b' + s(ic[0])·g'
   = 0`, que es una única relación de emparejamiento que el instalador puede
   fabricar a mano (p. ej. `γ = β`, `ic[0] = -α`). En esta familia **ningún punto
   de la clave es el infinito**.

La consecuencia práctica es la que decide el arreglo: **«rechazar la identidad»
es necesario y no es suficiente.** La familia 2 no tiene ninguna identidad que
rechazar; lo que tiene es `ic` sin ataduras, y lo que la detecta es otra regla
distinta: *toda* entrada `ic[i], i >= 1`, ata su word.

## 3. Las cinco familias, ejecutadas

`integrations/avalanche/test/P08DegenerateKey.t.sol`. Cada familia es un test
verde sobre el contrato de hoy: no afirman una intención, afirman lo que el
constructor hace.

| Familia | Clave | Por qué acepta todo | `n` en `verify` | Test |
|---|---|---|---|---|
| A | `α = O`, `γ = O`, `ic = [G1]×5` | `e(α,β) = 1` y `e(vk_x,γ) = 1` | 0 | `familyA_identityAlphaAndIdentityGammaAcceptEveryStatement` |
| B | `α = O`, `ic = [O]×5` | igual, y además `vk_x = O` | 0 | `familyB_identityAlphaAndNoBindingIcAcceptEveryStatement` |
| C | `β = O`, `ic = [O]×5` | `e(α,β) = 1`, `vk_x = O` | 0 | `familyC_identityBetaAndNoBindingIcAcceptEveryStatement` |
| D | `α = G1`, `β = γ = δ = G2`, `ic[0] = -G1`, `ic[1..4] = O` | `e(G1,G2)·e(-G1,G2) = 1`, y ningún word atado | 2 | `familyD_noIdentityAnywhereAndItStillAcceptsEveryStatement` |
| E | `α = G1`, `β = γ = δ = G2`, `ic = [G1, G1, O, G1, G1]` | sólo el word 1 queda libre: la misma prueba vale para todo valor de ese word | 3 | `familyE_oneIdentityIcLeavesThatWordUnbound` |

Lectura de la tabla:

- **A, B y C** son la que ya estaba documentada en `static-analysis-findings.md`
  §5.4 (la clave de sólo identidades). Son la rama `n == 0`, y la corrección
  «rechazar la identidad» las cierra.
- **D** no tiene ni un punto en el infinito. Es el contraejemplo a que la regla
  anterior baste: aquí la precompila **sí** corre, lee dos pares y responde «el
  producto es uno». El test incluye el control (`verify` con `C = G1` da `false`),
  para que quede establecido que el `true` es la precompila contestando y no el
  atajo `n == 0`.
- **E** es la clase parcial, y la más incómoda: la clave ata tres words de cuatro
  y la prueba es una prueba **real** (`C ≠ O`, `n = 3`). El test afirma las dos
  caras: cambiar el word 1 (2 → 9.999) no cambia el veredicto, y cambiar el 0, el
  2 o el 3 sí lo cambia. Si el word libre fuera `validator`, esto sería `P-01`
  otra vez por la puerta del verificador.

## 4. El arreglo mínimo

Una comprobación nueva, tres reglas, un sitio de llamada. No toca `verify`, no
toca `Bn254`, no toca la codificación de la clave y no cambia el digest (la clave
instalada sigue siendo la misma; lo que cambia es lo que se acepta instalar).

```diff
     constructor(VerifyingKey memory vk) {
         if (vk.ic.length == 0) revert InvalidVerifyingKey();
         if (!_wellFormed(vk)) revert InvalidVerifyingKey();
+        if (!_nonDegenerate(vk)) revert InvalidVerifyingKey();
         _vk.alpha1 = vk.alpha1;
```

```solidity
/// @dev Tres reglas, cada una necesaria:
///      1. `alpha1`, `beta2`, `gamma2` y `delta2` no son el infinito: si lo son,
///         `e(alpha1,beta2) = 1` o `e(vk_x,gamma2) = 1` dejan la ecuación sin
///         ninguna dependencia del statement.
///      2. `ic[i], i >= 1`, no es el infinito: esa entrada es lo único que ata
///         el input público `i - 1`. (`ic[0]` es el término constante y puede
///         serlo.)
///      3. Con 1 y 2, `e(vk_x, gamma2)` toma al menos dos valores distintos en
///         los statements admisibles, así que el producto no puede valer 1 para
///         todos ellos.
function _nonDegenerate(VerifyingKey memory vk) private pure returns (bool) {
    if (Bn254.isInfinity(vk.alpha1)) return false;
    if (_isInfinity2(vk.beta2) || _isInfinity2(vk.gamma2) || _isInfinity2(vk.delta2)) {
        return false;
    }
    for (uint256 i = 1; i < vk.ic.length; ++i) {
        if (Bn254.isInfinity(vk.ic[i])) return false;
    }
    return true;
}

function _isInfinity2(uint256[2][2] memory p) private pure returns (bool) {
    return Bn254.isInfinity(p[0]) || Bn254.isInfinity(p[1]);
}
```

**Por qué `||` y no `&&`: replicar la condición con la que `pushPair` descarta.**
`Bn254.pushPair` (`Bn254.sol:145`) borra el par cuando **cualquiera** de las dos
coordenadas de G2 es el origen (`isInfinity(g2[0]) || isInfinity(g2[1])`), y esa
es la condición que la comprobación tiene que espejar: un G2 con `x = O` e
`y ≠ O` hace que `verify` descarte el par `(vk_x, gamma2)`, y con él la única
dependencia del statement. Con `&&` esa clave **se instala**: `_wellFormed`
tampoco la ve, porque el par se borra antes de llegar a la precompila, así que no
queda nadie que la rechace. Medido en §4.2: la mutación `||` → `&&` hace fallar
`test_P08_aG2WithOneCoordinateAtTheOriginIsRefused` y la aserción de clase,
mientras las familias A–C siguen pasando —en ellas las dos coordenadas son cero y
`&&` también las rechaza—, que es exactamente por lo que ese test existe.

**El argumento de orden de grupo no vale en esta curva, y conviene dejarlo
escrito.** Es tentador justificar el `||` diciendo que un punto con `x = 0` tiene
orden 3 y uno con `y = 0` orden 2, fuera del subgrupo de orden `r`. En el twist de
EIP-197 (`y² = x³ + b2`, con `b2 = 3/(9+i)`) **no existe ninguno de los dos**:
`b2` no es un cuadrado en `Fp2` (criterio de Euler, `b2^((p²−1)/2) ≠ 1`), luego
`x = O` no tiene solución; y `#E'(Fp2) = h2·r` es impar, luego no hay 2-torsión y
`y = O` tampoco la tiene. Dicho de otro modo: **ningún punto de la curva tiene una
coordenada a cero**, así que un G2 medio-cero es *necesariamente* off-curve — y
por eso `_wellFormed` no puede ser quien lo pare, porque `pushPair` lo descarta
antes de que la precompila opine. El `||` es, entonces, una regla de validación de
entrada (espejo del predicado de descarte), no un argumento de pertenencia al
subgrupo. El cálculo, ejecutable, está en §6.

**Por qué `ic[0]` queda fuera: es el cable constante, no un input.** En la
combinación lineal `vk_x = ic[0] + Σ_i x_i·ic[i+1]`, `ic[0]` multiplica el cable
constante, que vale 1 en todo statement: es el término constante del lado público,
no el coeficiente de nada que el llamante elija. `ic[0] = O` dice «el término
constante es cero» y deja atados **todos** los inputs por `ic[i], i ≥ 1`; es una
clave legítima, y rechazarla prohibiría una clave que no deja nada sin atar. El
control positivo es `test_P08_icZeroAtInfinityWithEveryWordBoundInstalls` (instala,
`numPublicInputs == 4`). La familia D es el caso simétrico que impide confundir
las dos cosas: allí el término constante es un punto real y lo que falta es
justamente el binding de los inputs.

**Efecto medido.** El diff se aplicó en el árbol, se corrieron los tests y se
revirtió con
`git checkout -- integrations/avalanche/contracts/verifiers/Groth16Verifier.sol`
(árbol limpio, `git status` sin cambios en `contracts/`). Ese ida y vuelta es la
medición de la tabla. El **2026-11-02** el owner reclasificó `P-08` fuera de
`T1-M1` y el diff se aplicó para quedarse: §4.1. Las cifras de §4 son medidas, no
estimadas:

| | Sin arreglo | Con arreglo |
|---|---|---|
| `P08_RED=1 forge test --match-test test_P08_red_` | `FAIL: next call did not revert as expected` | **pasa** |
| las 5 familias A–E | **pasan** (afirman que se aceptan) | `FAIL: InvalidVerifyingKey()` en las cinco |
| `SlitherTriage` `wellFormed_theAllIdentityKeyIsAcceptedAndThenVerifiesAnything` | pasa | `FAIL: InvalidVerifyingKey()` (es el PoC: afirmaba la aceptación) |
| suite completa | 333 passed / 0 failed / 2 skipped | 328 passed / 6 failed / 1 skipped |
| resto de las 14 suites | — | **sin cambios** (incluye `M4dRealKey`, el extremo a extremo con la clave real) |

Es decir: el arreglo no tiene daño colateral. Los seis tests que fallan son
exactamente los seis que afirman el defecto, y los dos archivos que hubo que tocar
al aplicarlo fueron dos:

1. `test/P08DegenerateKey.t.sol` — quitar el gate `P08_RED` y convertir las cinco
   familias de «se acepta» a «se rechaza» (el test rojo ya es esa aserción).
2. `test/SlitherTriage.t.sol` — retirar
   `test_R6_37_wellFormed_theAllIdentityKeyIsAcceptedAndThenVerifiesAnything`,
   cuyo sustituto es el anterior.

La tabla es un registro del ida y vuelta, no del árbol de hoy: la primera fila
nombra el comando gateado que ya no existe (`grep -rn P08_RED test/` → sin
resultados) y el estado final es el de §4.1 —13 verdes, sin gate—.

### 4.1 Estado: aplicado el 2026-11-02

`P-08` salió de `T1-M1` por decisión del owner
(`docs/grants/team1-reserved-work.md` §6, decisión 7). El contrato está modificado
**en el árbol**: no hay commit, ni push, ni re-anclaje. El cambio entra en el
único re-anclaje, que sigue esperando al merge de `v0.2.3`; hasta entonces el
depósito sellado describe el `HEAD` anterior y eso es correcto, no un olvido. El
gate no lo nota porque `Groth16Verifier.sol` no está en
`verification/anchor_root.sha256` — 11/11 antes y después.

Qué cambió, exactamente:

- `contracts/verifiers/Groth16Verifier.sol`: `_nonDegenerate` y `_isInfinity2`,
  su llamada en el constructor, y el comentario de `verify` sobre `n == 0`, que
  vuelve a ser cierto y ahora dice por qué. El diff son **50 líneas añadidas y 6
  sustituidas**: 14 de código (la función, el helper y la llamada), 30 de
  documentación `///` que deriva las tres reglas, 4 de comentario `//` y 2 en
  blanco.
- `test/P08DegenerateKey.t.sol`: las cinco familias afirman el rechazo, el test
  «rojo» deja de estar gateado (`grep -rn P08_RED test/` → sin resultados) y se
  añade un **control positivo**: la misma clave de E con el compromiso que falta
  puesto vuelve a instalar. Sin él, un `_nonDegenerate` que rechazara *toda* clave
  de cuatro inputs pasaría las cinco familias. La evidencia de aceptación de cada
  familia queda en §3, medida contra el contrato de `47302e2`, y cada test la cita
  en su comentario para que la regresión se lea como una vuelta atrás.
- `test/SlitherTriage.t.sol`: el PoC de §5.4 pasa a
  `test_R6_37_wellFormed_theAllIdentityKeyIsRefused` y espera
  `InvalidVerifyingKey()`.

Medido **después** de aplicarlo (los conteos de suite y de tests son del
2026-11-03, con los cinco tests de §4.2; el gas se midió el 2026-11-02 y no se ha
movido desde entonces):

| Medición | Valor |
|---|---|
| `forge test` (15 suites) | **340 passed / 0 failed / 1 skipped** (el único skip es `SafeFork`, sin `FUJI_RPC_URL`) |
| `forge fmt --check` | limpio |
| `forge lint` | 4 notas, las cuatro preexistentes en `test/DeployScripts.t.sol` |
| `Groth16Verifier.verify` | 234,284 gas — **idéntico** |
| `verifyThreshold` | 306,253 cold / 247,211 warm — **idéntico** |
| `bash verification/audit-gate.sh` | PASS=11 FAIL=0 SKIP=0 |
| `test/P08DegenerateKey.t.sol` | 13 passed (antes: 6 passed + 1 skipped) |

El gas no se mueve porque la comprobación vive en el constructor y `verify` no
cambia una instrucción: la diferencia entre 333/0/2, 335/0/1 y 340/0/1 son los
tests, no el contrato.

**Lo que el arreglo no hace**: no rechaza una clave con `ic.length == 1` (cero
inputs públicos) aunque también sea degenerable. Se deja fuera a propósito: hay
tres tests en el árbol que instalan claves sin inputs públicos
(`SlitherTriage.t.sol:439`, `:488`, `:506`) para ejercitar la rama de cero
inputs, y una clave de cero inputs no es usable por el registry —`verify` exige
exactamente `ic.length - 1` words y el statement tiene cuatro—, así que es un
footgun de configuración, no una aceptación silenciosa. Si el owner quiere
cerrarlo, es una línea (`if (vk.ic.length < 2) return false;`) y tres tests que
reescribir; va como decisión aparte, no escondida en este diff.

### 4.2 Las dos mutaciones, ejecutadas

Un test que no se ha visto fallar no es evidencia de nada. Las dos formas de
debilitar `_nonDegenerate` sin cambiar su forma —el límite del bucle y el conector
de `_isInfinity2`— se aplicaron sobre el contrato del árbol y se revirtieron con
`git checkout -- contracts/verifiers/Groth16Verifier.sol` (`git diff` contra el
índice vacío al terminar):

| mutación | qué deja instalar | tests que fallan | resto |
|---|---|---|---|
| `for (uint256 i = 1; i < vk.ic.length - 1; ++i)` | el último `ic` | `test_P08_icPosition4AtInfinityIsRefused`, `test_P08_theConstructorRefusesEveryDegenerateKey` | 11/13 en verde |
| `_isInfinity2` con `&&` | un G2 con una coordenada a cero | `test_P08_aG2WithOneCoordinateAtTheOriginIsRefused`, `test_P08_theConstructorRefusesEveryDegenerateKey` | 11/13 en verde |

Bajo la primera mutación las posiciones 1 y 3 siguen rechazándose —el bucle
truncado aún las cubre—, y bajo la segunda siguen rechazándose las familias A–C,
cuyo G2 de identidad tiene las dos coordenadas a cero. Eso es lo que hace que cada
test nuevo sea necesario y no decorativo: ninguno de los cinco tests que ya había
distingue las dos implementaciones. Restaurado el contrato, `13/13`.

## 5. Lo que ninguna comprobación on-chain puede hacer

La regla 2 exige que cada `ic[i]` sea distinto del infinito, no que sea
*independiente*. Una clave con `ic[1] = -ic[2]` ata la combinación `x_0 - x_1` y
deja libres `x_0` y `x_1` por separado, y **decidir si dos puntos de G1 son
múltiplos uno del otro es el logaritmo discreto**. Ningún constructor lo puede
comprobar; ninguna corrección de este contrato puede cerrarlo. Eso es propiedad
de la **procedencia** de la clave, o sea, de la ceremonia: una clave generada por
un `setup` honesto sobre el circuito correcto no tiene esa forma, y una clave
elegida por quien despliega sí puede tenerla. La comprobación on-chain sube el
listón de «clave basura por accidente» a «clave fabricada a propósito», y ahí
termina.

Por eso `P-08` es precondición de `G3` y no sustituto: cerrar `P-08` impide que
una clave con un punto en el infinito se instale, y `G3` es lo que hace que la
clave instalada no la haya elegido una sola parte.

## 6. Reproducción

```bash
cd integrations/avalanche

# estado del árbol desde el 2026-11-02: las cinco familias se rechazan, y las tres
# posiciones de ic y los seis G2 medio-cero también
forge test --match-path test/P08DegenerateKey.t.sol
# Ran 13 tests: 13 passed; 0 failed; 0 skipped

# y la aserción de clase, que es la que fallaba antes del arreglo
forge test --match-test test_P08_theConstructorRefusesEveryDegenerateKey
# [PASS]  (antes del diff: FAIL: next call did not revert as expected)

# las dos mutaciones de §4.2: se aplican en sitio, se mide y se revierte
#
# La primera no se puede hacer con un `sed` de una línea: el árbol tiene tres
# bucles `for (... i < vk.ic.length; ++i)` —el del constructor, el de
# `_wellFormed` y el de `_nonDegenerate`— y hay que tocar sólo el tercero, así que
# el reemplazo lleva contexto (el cuerpo `if (Bn254.isInfinity(...))` lo aísla).
python3 - <<'PY'
import pathlib
f = pathlib.Path('contracts/verifiers/Groth16Verifier.sol')
old = ('for (uint256 i = 1; i < vk.ic.length; ++i) {\n'
       '            if (Bn254.isInfinity(vk.ic[i])) return false;')
new = ('for (uint256 i = 1; i < vk.ic.length - 1; ++i) {\n'
       '            if (Bn254.isInfinity(vk.ic[i])) return false;')
s = f.read_text()
assert s.count(old) == 1, 'el cuerpo del bucle no es único'
f.write_text(s.replace(old, new))
PY
forge test --match-path test/P08DegenerateKey.t.sol   # 11 passed; 2 failed
git checkout -- contracts/verifiers/Groth16Verifier.sol

# `_isInfinity2` con &&: aquí sí basta un `sed`, la línea es única
sed -i 's/isInfinity(p\[0\]) || Bn254.isInfinity(p\[1\])/isInfinity(p[0]) \&\& Bn254.isInfinity(p[1])/' \
  contracts/verifiers/Groth16Verifier.sol
forge test --match-path test/P08DegenerateKey.t.sol   # 11 passed; 2 failed
git checkout -- contracts/verifiers/Groth16Verifier.sol
```

**El cálculo de §4** —`b2` no es cuadrado en `Fp2` y `#E'(Fp2)` es impar, así que
ningún punto del twist tiene una coordenada a cero— se reproduce sin dependencias:

```python
p = 21888242871839275222246405745257275088696311157297823662689037894645226208583
r = 21888242871839275222246405745257275088548364400416034343698204186575808495617
h2 = 21888242871839275222246405745257275088844257914179612981679871602714643921549

class F2:  # Fp[i]/(i^2+1)
    def __init__(s, a, b=0): s.a, s.b = a % p, b % p
    def __mul__(s, o): return F2(s.a*o.a - s.b*o.b, s.a*o.b + s.b*o.a)
    def __neg__(s): return F2(-s.a, -s.b)
    def __pow__(s, e):
        res, base = F2(1), s
        while e:
            if e & 1: res = res * base
            base = base * base; e >>= 1
        return res
    def __eq__(s, o): return s.a == o.a and s.b == o.b

def inv(x):
    n = (x.a*x.a + x.b*x.b) % p
    ni = pow(n, -1, p)
    return F2(x.a * ni, -x.b * ni)

b2 = F2(3) * inv(F2(9, 1))      # EIP-197: y^2 = x^3 + 3/(9+i)
n = p*p - 1
print('x = O has a solution:', b2 ** (n // 2) == F2(1))      # False
print('y = O has a solution:', (-b2) ** (n // 3) == F2(1))   # False
print("#E'(Fp2) = h2*r is odd:", (h2 * r) % 2 == 1)          # True
```

El «antes» de la tabla de §4 se midió sobre el contrato de `47302e2`: las cinco
familias instalaban y el rojo fallaba. Ya no se puede re-correr —esas claves no
instalan— y por eso cada test cita en su comentario qué hacía el contrato anterior.

## 7. Qué se le pide al owner

1. ~~Reclasificar `P-08` de `T1-M1` al carril libre, o absorberlo en el trabajo de
   `G3`~~ — **hecho el 2026-11-02**: decisión 7 de `team1-reserved-work.md` §6,
   aplicado el mismo día (§4.1).
2. El cambio de contrato entra en el re-anclaje único junto con lo que haya
   pendiente, **no antes del merge de `v0.2.3`**; arrastra los dos archivos de test
   de §4, y ya los arrastró: no queda trabajo de test pendiente.
3. Lo que sigue en pie de la petición original: este documento deja dicho, con
   test ejecutable, exactamente qué se estaba aceptando al desplegar antes del
   arreglo. Eso es lo que `P-08` pedía para poder decidir sin reabrir
   `audit-2026-10-20-in-progress.md:560`.
