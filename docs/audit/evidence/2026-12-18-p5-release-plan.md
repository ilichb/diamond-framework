# v0.3.0 — plan de cierre P5, release y custodia

**Fecha:** 2026-12-18 (America/Caracas). **Rama:** `audit/gap01-numbers`.
**HEAD de referencia:** `45e1fde`. **Estado:** plan; nada de lo que sigue se ha
ejecutado en este documento. No edita paper, registro, gate, scripts, tests,
contratos, ancla ni ficheros sellados.

**Decisiones abiertas:** se recogen en
[`2026-12-18-open-decisions.md`](2026-12-18-open-decisions.md). Este documento no
las decide; da el orden y los comandos para cuando Ilich las cierre.

**DOI de v0.3.0 (reservado por Ilich, no verificado en este entorno):**
`10.5281/zenodo.25340637`. DOI publicado de v0.2.3: `10.5281/zenodo.23931553`.
Concepto: `10.5281/zenodo.23268373`.

## 0. Base medida en `45e1fde`

| Comprobación | Resultado |
|---|---|
| `dgate check --root . --core` | G1–G10 PASS, G11 **FAIL** (`PASS=10 FAIL=1`) |
| Causa de G11 | `verification/audit-gate.sh` y `verification/run_all.sh` cambiaron después del último ancla; el resto de pares coinciden |
| Root commiteado | `sha256sum verification/anchor_root.sha256` = `12bca5b897120226900b2ac9e8f8e8199e52b16dc5202633ec465e021e7a1942` |
| Recibo OTS actual | `.ots` de 910 B, sha256 `bb810cc1b4120c97ca995bef278ee72de81c4497595bdce596683e38972a1aaf`; `ots info` declara `File sha256 hash: 9ed62b811cbc389b917b903f3d917b4b49138e2551410c30e3f7f8f1ec823315`, que **no** es el root actual |
| `ots verify` actual | `File does not match original!` — el recibo no cubre el root commiteado hoy |
| `audit_manifest.sha256` | `# Audit Manifest (UTC) 2026-12-16T23:46:21Z`, HEAD anclado `7b2bbc6a948de408393b85373d8e92707e08a65e` |
| Determinismo | `COMPARED 38 DIFFERENCES 0`; G3 PASS |
| DOI v0.3.0 | reservado por Ilich; `doi.org` devuelve 404 y la API/registro de Zenodo 403 sin autenticación en este entorno |

Comandos y salidas resumidas:

```bash
python3 ~/.dsh/skills/diamond-method/tools/dgate.py check --root . --core
# ... G11 FAIL verification/anchor_root.sha256 DISCREPA del re-derivado
# PASS=10 FAIL=1 SKIP=0

sha256sum verification/anchor_root.sha256
# 12bca5b8...

ots info verification/anchor_root.sha256.ots | head -1
# File sha256 hash: 9ed62b81...

ots verify verification/anchor_root.sha256.ots
# Assuming target filename is 'verification/anchor_root.sha256'
# File does not match original!
```

**Lectura honesta:** G11 está en FAIL por deuda de re-anclaje, no por una deriva
de los 38 outputs (G1–G10 están en PASS). El `.ots` que hay en el árbol está
documentado en `docs/audit/anchor-receipts.md` §R-2 como recibo del root
`9ed62b81…` (2026-12-09); el root commiteado hoy es `12bca5b8…` (29c6772,
2026-12-16). Ni el root actual ni el `.ots` actual deben presentarse como
cerrados: el plan es re-anclar una vez y sellar el root final.

## 1. Definición de hecho de v0.3.0

v0.3.0 no está listo hasta que se cumplan **todos** estos puntos:

- [ ] Las decisiones abiertas de contenido están cerradas y registradas
      (`2026-12-18-open-decisions.md`).
- [ ] `docs/paper/main.tex` contiene la edición única v0.3.0: etiquetas
      V3/M4d, 4 discrepancias P5, Fuji 2026-12-16, Foundry, deep, Halmos,
      Lean, AI disclosure y límites declarados. Si Ilich decide no incluir
      alguna, la omisión queda escrita, no implícita.
- [ ] `docs/audit/claim-registry.csv` regenerado con el tokenizador ampliado y
      los punteros/transformaciones; `dgate check` G4/G5/G6 en PASS.
- [ ] `CITATION.cff`, `.zenodo.json`, `README.md`, badge y
      `docs/paper/releases/README.md` dicen `0.3.0` y el DOI confirmado.
- [ ] PDF v0.3.0 congelado en `docs/paper/releases/` y con hashes registrados.
- [ ] Notas `v0.3.0-notes.md` y checklist `v0.3.0-zenodo-deposit.md` escritas.
- [ ] Commit de contenido; **un solo** re-anclaje; OTS del root final; recibo
      anotado fuera del root.
- [ ] `bash verification/audit-gate.sh` = `PASS=11 FAIL=0 SKIP=0`;
      `dgate check` = `PASS=17 FAIL=0 SKIP=0`.
- [ ] DOI `25340637` confirmado como el que Zenodo minta, o sustituido por el
      que minta; el depósito se hizo a mano y se leyó de vuelta.
- [ ] Tag `v0.3.0` y GitHub Release sobre el último commit de documentación;
      asset PDF re-descargado y re-hasheado.
- [ ] Límites: Halmos no concluido (si sigue así), deep es fuzzing con muestra,
      Lean son 7 modelos algebraicos, verifier de desarrollo, token mock, un
      validador, sin auditoría externa, sin mainnet.

## 2. Checklist de ficheros y metadatos

### 2.1 Ficheros que se tocan antes del ancla

| Fichero | Qué debe llevar v0.3.0 | Comprobación |
|---|---|---|
| `docs/paper/main.tex` | Contenido v0.3.0. No lleva versión ni DOI en v0.2.3; añadirlos sería una decisión de Ilich y quedaría **sellado** | `grep` de las cifras y etiquetas; G8/G9; `sha256sum` |
| `docs/audit/claim-registry.csv` | Registro regenerado tras la edición; 0 huérfanas | G4; `dgate numbers` |
| `docs/paper/releases/diamond-framework-YYYY-MM-DD.pdf` | Snapshot congelado del PDF v0.3.0 | `pdfinfo`, `sha256sum`, `md5sum`, `wc -c` |
| `docs/paper/releases/v0.3.0-notes.md` | Nota de release: artefacto, fuente, DOI, root, OTS, cambios, lo que no cambia, límites | revisión humana |
| `docs/paper/releases/v0.3.0-zenodo-deposit.md` | Checklist del depósito y lectura de vuelta | revisión humana |
| `docs/paper/releases/README.md` | Alta del PDF v0.3.0 y estado de publicación | `sha256sum` del PDF |
| `verification/deposit_check.py` | `PREVIOUS_ID`/`PREVIOUS_DOI` a v0.2.3, `LOCAL_FILES` con el PDF v0.3.0, acciones de la versión anterior | se ejecuta tras publicar |
| `docs/audit/anchor-receipts.md` | Nueva entrada de recibo (p. ej. `R-19`; ver nota de numeración) | fuera del root |

Orden interno recomendado: cerrar paper → regenerar registro → construir y
congelar PDF → escribir notas/checklist → actualizar metadatos → **commit de
contenido** → ancla. El ancla va después de que los 11 ficheros estén en su
forma final; los PDF, notas, README, CITATION y `.zenodo.json` no están en ella,
pero se commitean con el lote para que el tag los contenga.

### 2.2 Versión, CITATION, Zenodo, badge y notas

- **`CITATION.cff`:** `version: 0.3.0`; `date-released` y
  `preferred-citation.date-released` con la fecha real de publicación (no la del
  freeze, salvo que coincidan); añadir el DOI v0.3.0 **solo cuando esté
  confirmado**; conservar los DOI de v0.2.3, v0.2.2, v0.1.0 y el concepto;
  actualizar `preferred-citation.version`; actualizar el comentario de
  procedencia del artefacto.
- **`.zenodo.json`:** `version: "0.3.0"`; `publication_date` con la fecha que
  llevará el registro; `description` nueva (cuatro párrafos, en el mismo estilo
  de v0.2.3, con los bytes y hashes de v0.3.0); `related_identifiers`:
  `isVersionOf` → concepto `10.5281/zenodo.23268373`, `references` →
  `10.5281/zenodo.23931553` (v0.2.3), `isSupplementTo` → repo. **No** añadir
  `isIdenticalTo` al propio DOI: el registro v0.2.3 vio ese defecto
  autorreferente y se corrigió el 2026-12-07 (ver
  `v0.2.3-zenodo-deposit.md`, "Two related-identifier defects"). El vínculo de
  versión se forma con el concepto y el formulario de Zenodo.
- **`README.md`:** badge `Paper: v0.3.0` (hoy línea 13) apuntando al DOI
  confirmado; sección de cita y BibTeX a `0.3.0`; lista de versiones mantiene
  v0.2.3 como superseded; badge de concepto intacto.
- **`docs/paper/releases/README.md`:** entrada nueva en "Files" con páginas,
  bytes y sha256; sección "Publication status (v0.3.0)" con DOI, Zenodo, tag y
  Release, y una nota que no reescribe v0.2.3.
- **`docs/paper/releases/v0.3.0-notes.md`:** mismo patrón que v0.2.3-notes:
  artefacto, fuente, DOI, root del ancla, estado OTS, qué cambia, qué no cambia,
  dos números que no deben concluirse y límites. Si el OTS sigue pendiente,
  decirlo con esas palabras.
- **`docs/paper/releases/v0.3.0-zenodo-deposit.md`:** dos ficheros (PDF y
  `main.tex`) con bytes, sha256 y md5; metadatos para pegar; orden de
  operaciones; qué se comprobó tras publicar; desviaciones. El PDF se sube
  primero y `main.tex` después; se borran los dos ficheros heredados.
- **DOI:** el depósito es **manual y lo hace Ilich**. La lección de v0.2.2 es que
  un DOI reservado no es el DOI minteado (`23650061` reservado frente a
  `23651484` publicado); la de v0.2.3 es que el formulario no debe llevar pegado
  un DOI de versión. No insertar `25340637` en CITATION, badge, notas ni release
  notes hasta que Ilich lo confirme contra Zenodo autenticado; si Zenodo minta
  otro, usar el minteado. Mientras tanto se puede escribir "DOI reservado
  pendiente de confirmar" en los borradores, nunca como DOI publicado.

### 2.3 Qué está dentro del ancla y qué no

El `anchor_root.sha256` actual sella exactamente **11 pares**, en este orden:
`docs/paper/main.tex`, `verification/output_manifest.txt`,
`verification/output_manifest.sha256`, `verification/audit-gate.sh`,
`verification/fase0_anchor.sh`, `verification/run_all.sh`,
`.github/workflows/audit-gate.yml`, `docs/audit/claim-registry.csv`,
`docs/audit/numerical-verification.md`,
`docs/audit/content-audit-pending.md` y `verification/count_manifest.txt`
(orden derivado de `fase0_anchor.sh` / `dgate.py`).

| Dentro del root | Fuera del root (estado, metadata, evidencia) |
|---|---|
| Paper fuente, registro de claims, F-log, C-log | PDF de release y notas |
| Verificador, generador, harness y workflow de CI | `CITATION.cff`, `.zenodo.json`, `README.md`, `releases/README.md` |
| Lista cerrada y hashes de outputs, conteos | `verification/deposit_check.py`, `docs/audit/anchor-receipts.md`, `open-items.md` |
| — | `.ots`, `audit_manifest.sha256` (timestamps/HEAD), `fase1_determinism_evidence.txt`, `baseline_verified/` |

Consecuencias que hay que decir, no ocultar:

- El **PDF no está sellado** por el root. Lo que lo liga a la fuente es la
  coincidencia `main.tex` ↔ PDF documentada y sus hashes; un rebuild no es
  byte-idéntico porque el trailer lleva fecha de creación. El `ots` atestigua el
  root, **no** el PDF, las notas, el DOI ni el badge.
- La fecha/HEAD de `audit_manifest.sha256` no son deterministas y por eso no
  entran en el root; G10 los forma por separado.
- `fase1_determinism_evidence.txt` no está en el root (límite D13 ya declarado
  en `anchor-receipts.md`). G3 lo lee, pero G11 no lo cubre. Cambiarlo no exige
  re-anclar; por tanto no es prueba de inmutabilidad. Este plan no amplía el
  ancla a 12 pares: hacerlo cambiaría `fase0_anchor.sh`, `dgate.py` y el
  contrato de 11 pares, y no es necesario para publicar si se declara el límite.
  Si Ilich quiere cerrarlo, es una decisión aparte que pide su propio ancla y
  selftest.

## 3. Comandos exactos

Todos se ejecutan desde `/home/ilich/Escritorio/diamond-framework` salvo que se
indique `cd docs/paper`. `DG` es el kit del Protocolo Diamond.

### 3.1 Construir y congelar el PDF

```bash
cd docs/paper
for pass in 1 2 3; do
    pdflatex -interaction=nonstopmode -halt-on-error main.tex >/dev/null
done

grep -c '^!' main.log || true             # esperado: 0
grep -c 'Undefined' main.log || true      # esperado: 0
grep -c 'Overfull' main.log || true       # esperado: 0
grep -c 'Underfull' main.log || true      # esperado: 0
pdfinfo main.pdf | grep -E '^(Pages|Title|Author|Subject|Keywords):'
```

G9 compila dos pasadas a un directorio temporal; el release usa **tres**
pasadas (así se hizo v0.2.3). El ×3 es para el PDF congelado; no cambia la
definición de G9. La fecha del nombre es la del **freeze local**, no la del
`CreationDate` ni la de `date -u` si cruza medianoche; fíjala explícitamente:

```bash
cd /home/ilich/Escritorio/diamond-framework
REL="docs/paper/releases/diamond-framework-YYYY-MM-DD.pdf"
test ! -e "$REL"                          # nunca sobrescribir un snapshot
cp docs/paper/main.pdf "$REL"
pdfinfo "$REL" | grep '^Pages:'
sha256sum docs/paper/main.tex "$REL"
md5sum docs/paper/main.tex "$REL"
wc -c docs/paper/main.tex "$REL"
```

El PDF, sus páginas y sus bytes se registran en `v0.3.0-notes.md`, en
`releases/README.md` y en `v0.3.0-zenodo-deposit.md`. No se re-exporta un
snapshot: si cambia la fuente, se construye y congela uno nuevo con otra fecha.

### 3.2 Ancla (única) y gate

Cerrar las decisiones, aplicar la edición única del paper, regenerar el registro,
construir/congelar el PDF y hacer el **commit de contenido**. Solo entonces:

```bash
cd /home/ilich/Escritorio/diamond-framework
DG=~/.dsh/skills/diamond-method/tools/dgate.py

# 1) Re-derived baseline y comprobación de que los 11 están en su forma final
python3 "$DG" check --root . --core

# 2) Generador del repo (escribe los tres manifiestos)
bash verification/fase0_anchor.sh

# 3) Comprobación independiente: no escribe el ancla si discrepa
bash verification/fase0_anchor.sh --check
python3 "$DG" anchor --root . --check

# 4) Commit de los tres manifiestos
git add verification/output_manifest.sha256 \
        verification/audit_manifest.sha256 \
        verification/anchor_root.sha256
git commit -m "release: seal v0.3.0 anchor"

# 5) Gate completo
bash verification/audit-gate.sh
python3 "$DG" check --root .
```

`dgate anchor --root .` sin `--check` produce los mismos tres ficheros que
`fase0_anchor.sh`; no hace falta ejecutar los dos generadores. Si se usa el kit
como generador y `fase0_anchor.sh --check` como verificación, la cadena se
comporta igual; lo contrario también. El `HEAD` que queda escrito en
`audit_manifest.sha256` es el del commit de contenido (padre del commit del
ancla); G10 acepta que sea ancestro. **No tocar ninguno de los 11 ficheros
después de este punto**: volvería a exigir ancla y recibos nuevos.

No se ancla a mitad de P5. El re-anclaje pendiente que hoy hace fallar G11 es
precisamente la deuda que este único ancla cierra; no se "arregla" generando un
root intermedio.

### 3.3 OTS: archivar el recibo viejo, sellar el root final, verificar

El `.ots` actual atestigua `9ed62b81…`, no el root actual. Antes de sellar el
root final hay que apartarlo; se conserva en `verification/ots-history/`, y el
nombre usa el root que el recibo atestigua, no el root nuevo:

```bash
cd /home/ilich/Escritorio/diamond-framework

# 1) Archivar el recibo del root anterior (9ed62b81...), no el nuevo
OLDROOT="$(ots info verification/anchor_root.sha256.ots \
    | awk '/^File sha256 hash:/{print $4; exit}')"
test -n "$OLDROOT"
test ! -e "verification/ots-history/anchor_root-${OLDROOT:0:8}.sha256.ots"
git mv verification/anchor_root.sha256.ots \
       "verification/ots-history/anchor_root-${OLDROOT:0:8}.sha256.ots"

# 2) Sellar el root final (esto envía el hash a los calendarios; no toca el root)
ots stamp verification/anchor_root.sha256 2>&1 | tee /tmp/ots-stamp-v030.log

# 3) El recibo debe apuntar al root final, no a otro
sha256sum verification/anchor_root.sha256
ots info verification/anchor_root.sha256.ots | head -5
sha256sum verification/anchor_root.sha256.ots
wc -c verification/anchor_root.sha256.ots

# 4) Verificación. Sin nodo Bitcoin, un pendiente sale con exit 1 y lo dice;
#    no se presenta como confirmado.
ots verify verification/anchor_root.sha256.ots; echo "ots verify exit=$?"
```

Después, cuando los calendarios agregen:

```bash
ots upgrade verification/anchor_root.sha256.ots
ots info verification/anchor_root.sha256.ots | grep -c BitcoinBlockHeaderAttestation
ots verify verification/anchor_root.sha256.ots
```

`ots stamp` y `ots upgrade` no cambian el root ni los 11 ficheros; el `.ots`
está fuera del root a propósito (`grep -c 'anchor_root.sha256.ots'
verification/anchor_root.sha256` debe ser 0). El `.ots.bak` que deja `upgrade`
está ignorado por `.gitignore`.

**Qué se registra y dónde.** El recibo se anota en
`docs/audit/anchor-receipts.md` (fuera del root), en una entrada nueva. Valores
obligatorios: fecha UTC del sello; HEAD cuyo árbol se selló; SHA-256 del root;
tamaño y SHA-256 del `.ots`; ruta del recibo archivado; calendarios; número de
`PendingAttestation` y de `BitcoinBlockHeaderAttestation` derivados de
`ots info`; salida exacta de `ots verify` (y si falta nodo); y el límite: **el
sello atestigua el root, no el PDF, ni el DOI, ni el resultado de las guardas**.
No se declara "verificado en Bitcoin" sin la comprobación criptográfica
completa. La numeración siguiente es `R-19` (la entrada `R-2` duplicada del
2026-12-09 es un defecto de numeración del propio fichero; no se reescribe el
pasado sin decisión).

### 3.4 Commit, tag y Release

Después de publicar en Zenodo y de leer el registro de vuelta:

```bash
cd /home/ilich/Escritorio/diamond-framework

# Propagación del DOI confirmado (metadatos, fuera del ancla)
git add CITATION.cff .zenodo.json README.md \
        docs/paper/releases/README.md \
        docs/paper/releases/v0.3.0-notes.md \
        docs/paper/releases/v0.3.0-zenodo-deposit.md \
        verification/deposit_check.py
git commit -m "docs: record v0.3.0 DOI and deposit"

# Tag anotado en el último commit de documentación de la versión
git tag -a v0.3.0 -m "Diamond Framework v0.3.0"
git push origin main --follow-tags      # decisión de Ilich; no se ejecuta aquí
gh release create v0.3.0 \
    --title "v0.3.0" \
    --notes-file docs/paper/releases/v0.3.0-notes.md \
    docs/paper/releases/diamond-framework-YYYY-MM-DD.pdf
```

El tag va en el **último commit de documentación**, no antes de la propagación
del DOI; así contiene el DOI que lo nombra. La rama debe estar mergida a `main`
por decisión de Ilich (v0.2.3 se mergeó por fast-forward antes del depósito).
No se hace push ni tag en esta tarea. Si el `gh` local no tiene `--verify-tag`,
comprobar el tag remoto con `git ls-remote origin refs/tags/v0.3.0` como en
v0.2.3.

Verificación posterior al depósito (el depósito es manual, Ilich):

```bash
curl -sS https://zenodo.org/api/records/<record_id> \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["metadata"]["version"], d["doi"], d.get("conceptdoi")); print([(f["key"], f["checksum"]) for f in d["files"]])'
python3 verification/deposit_check.py
```

`deposit_check.py` hay que actualizarlo antes: hoy está fijado a v0.2.3
(`PREVIOUS_ID = 23651484` y `LOCAL_FILES` con el PDF 2026-10-29). Si no se
actualiza, su PASS no prueba v0.3.0. La versión anterior (v0.2.3) debe quedar
con `isObsoletedBy` → DOI nuevo (Zenodo no ofrece `isCorrectedBy`). La descripción
del registro se lee de vuelta contra la del checklist: v0.2.3 publicó por error
la descripción de v0.2.2 y hubo que corregirla el 2026-11-05.

## 4. Orden que no bloquea y qué se puede hacer antes del DOI

El DOI **no está en el ancla**: se propaga en `CITATION.cff`, `.zenodo.json`,
README, badge y notas, que son estado/metadata. Por tanto se puede avanzar casi
todo sin esperar a que Ilich confirme `25340637`:

| Etapa | ¿Antes de confirmar DOI? | Nota |
|---|---|---|
| Paper v0.3.0 + registro regenerado | Sí | Si el paper no lleva DOI, esta edición no depende de él. Añadirlo al paper es una decisión de Ilich y volvería el PDF/ancla dependientes |
| Build y freeze del PDF; notas/checklist en borrador | Sí | Dejar el DOI como "pendiente" en el borrador; no publicar el borrador como definitivo |
| Commit de contenido | Sí | PDF, notas y metadata pueden ir en el lote; si el DOI no está, difiere solo los campos del DOI |
| Ancla única + `--check` | Sí | Los 11 ficheros son fuente/verificador/registro; no contienen DOI |
| `ots stamp` + recibo | Sí | El reloj de Bitcoin arranca antes de la confirmación del DOI; no bloquea |
| `audit-gate` / `dgate check` | Sí | G11 debe pasar ya con el ancla única |
| Confirmación del DOI | Es la espera | Sesión autenticada de Ilich; no verificable desde este entorno |
| Depósito Zenodo manual | Después de confirmar/decidir | Se puede hacer con el PDF ya congelado; no depende de metadata del repo |
| Propagación del DOI, `deposit_check`, tag/Release | Después del depósito | No mueve el root porque son ficheros fuera del ancla |
| Lectura de vuelta y rehash | Después | Es el cierre real; no sustituible por "debería coincidir" |

La única secuencia que **no** se debe hacer es anclar antes de terminar la
edición del paper/registro o después de cualquier retoque de los 11. Tampoco se
ancla dos veces para "ir avanzando": el segundo ancla y el segundo `ots` serían
el precio de un cambio evitable. Si el DOI se confirma antes del commit de
contenido, ponlo ya en la metadata (no en el paper si no se decidió); si se
confirma después, añádelo en el commit de propagación sin tocar el ancla.

## 5. Riesgos y mitigaciones

| Riesgo | Evidencia/estado | Mitigación |
|---|---|---|
| **DOI `25340637` no verificado** | En este entorno `doi.org` → 404 y Zenodo API/registro → 403 sin auth; incluso `23931553` da 403 desde aquí. La 403 es del entorno; no prueba que el DOI exista ni que no exista. v0.2.2 reservó `23650061` y se minteó `23651484` | Confirmar con sesión autenticada de Ilich antes de escribirlo como publicado; si Zenodo minta otro, usar el minteado; hasta entonces, "reservado, pendiente" y nada de citarlo como DOI final |
| **Depósito manual** | Lo hace Ilich; v0.2.3 publicó la descripción de v0.2.2 y hubo que corregirla; Zenodo fija la fecha real de publicación | Checklist con lectura de vuelta; verificar versión, descripción, fecha, ficheros/md5, relaciones, `conceptdoi`; borrar heredados y subir PDF primero; actualizar `deposit_check.py`; no pegar DOI de versión |
| **Un solo anclaje** | Cualquier cambio en uno de los 11 después del ancla invalida G11 y exige ancla + `.ots` nuevos; el plan es uno | Congelar los 11 antes del ancla; `fase0_anchor.sh --check` y `dgate anchor --check`; no mezclar fix de protocolo con edición del paper; si Ilich cambia el paper después, es otro ancla y otro OTS |
| **G11 FAIL hoy** | Root `12bca5b8…` no coincide con `audit-gate.sh` y `run_all.sh` vivos; reportado en §0 | Es deuda conocida de P5, no se oculta; se re-ancla una vez al final; no se publica 11/11 antes |
| **`.ots` actual no cubre el root actual** | `ots info` declara `9ed62b81…`; `ots verify` dice `File does not match original!`; el root vivo es `12bca5b8…` | Archivar el recibo viejo en `ots-history` y sellar el root final; no citar el `.ots` actual como evidencia del root actual |
| **OTS pendiente / sin nodo Bitcoin** | El cliente puede terminar con `PendingAttestation`; sin nodo, `ots verify` sale 1 por falta de encabezados, no por un hash incorrecto | Registrar el estado literal; `ots upgrade` posterior; no llamar "confirmado" a un pendiente; el `.ots` va fuera del root |
| **Paquetes de release** | PDF, notas, CITATION y `.zenodo.json` no están en el root; el depósito son dos ficheros; el working tree tiene artefactos de build | Verificar hashes del PDF/`main.tex`; subir solo PDF y `main.tex`; asset de GitHub re-descargado y re-hasheado; no incluir `target/`, logs, claves, sesiones privadas ni metodología de agentes (G-Aud-10) |
| **Metadatos desactualizados o incoherentes** | `deposit_check.py` aún fijado a v0.2.3; `provenance-summary.md` tiene cifras anteriores a `45e1fde`; X2 comprueba versión/DOI/badge/notas | Actualizar checker y metadatos en el mismo lote; leer de vuelta; no confiar en un PASS viejo; `dgate check` X2/X3/X4/X5/X6 |
| **Cifras del paper sin cierre** | 4 discrepancias P5 (26.6; 4.8e-16; 3.9 s ×2 citas), 149 pendientes del conjunto principal (303 `needs_label` globales, estado medido en `45e1fde`) y Halmos inconcluso | No imprimir/cerrar el paper hasta la disposición; declarar lo que siga abierto; no sustituir una cifra por otra sin script/salida; revisar etiquetas V3/M4d |
| **Fecha de snapshot** | El nombre del PDF usa la fecha local de freeze; `date -u` puede dar el día siguiente | Fijar `REL` explícitamente; no sobrescribir; registrar la fecha y su depósito |
| **Alcance externo** | Verifier de desarrollo, token mock, un validador, sin auditoría externa, sin mainnet, sin ceremonia | Declararlo en notas/paper; no llamar "auditado" ni "production"; no heredar de v0.2.3 frases que ya no aplican |
| **Backup/restore** | Bundle y restore verificados (`ots-backup-2026-12-09`); backup cifrado de claves no auditado; gitleaks 8.30.1 (historial completo, 2026-12-14, 561 commits): 42 hallazgos generic-api-key clasificados como no secretos; no se afirma sin incidente | No convertir "no auditado" en "expuesto"; no afirmar un incidente que no consta; registrar el límite y no mezclar la rotación con P5 |

## 6. Lo que este plan no hace

No edita el paper, el registro, el gate, `run_all`, tests, contratos, ancla ni
sellados; no construye el PDF; no ejecuta el ancla ni OTS; no verifica el DOI con
credenciales; no decide R1CS, fixture, ORCH-001, claves ni el contenido de
v0.3.0. Esas decisiones y su evidencia están en
[`2026-12-18-open-decisions.md`](2026-12-18-open-decisions.md).
