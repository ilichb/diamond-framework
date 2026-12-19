# Pares sellados frente al `anchor_root.sha256` actual

**Fecha:** 2026-12-19 (America/Caracas). **Rama:** `audit/gap01-numbers`.
**HEAD medido:** `32df2ab` (`docs: refresh diff after secret-scan and 38 edits`).
**Estado:** diagnóstico; no edita los 11 pares, no re-ancla, no hace push.

## 1. Resultado

El root que el repositorio mantiene sellado es **el antiguo**: el fichero
`verification/anchor_root.sha256` sigue siendo el root `12bca5b8…` de `29c6772`
(2026-12-16) y su entrada de `docs/paper/main.tex` es la de **v0.2.3**
(`21efaaf0…`). En `32df2ab` hay **5 de los 11 pares cambiados** respecto a ese
root; los otros 6 están intactos. Re-derivado el root en un directorio
desechable, hoy daría `1148877e…`, que **no** está commiteado ni debe citarse
como definitivo mientras queden cambios en los 11.

| Comprobación | Resultado |
|---|---|
| `sha256sum verification/anchor_root.sha256` | `12bca5b897120226900b2ac9e8f8e8199e52b16dc5202633ec465e021e7a1942` |
| Último commit que toca `anchor_root.sha256` | `29c6772` (2026-12-16) |
| `git diff 29c6772..HEAD -- verification/anchor_root.sha256` | vacío |
| Pares cambiados / iguales | 5 / 6 |
| Root re-derivado en `32df2ab` (dir temporal) | `1148877e68c19eb9a63e022b72519445a91b868f2185e26c4dfde32961a44e69` |
| `dgate check --root . --core` | G10 y G11 FAIL (`PASS=9 FAIL=2`) |
| `bash verification/audit-gate.sh` | G10 y G11 FAIL (`PASS=9 FAIL=2`) |
| `bash verification/fase0_anchor.sh --check` | `audit_manifest.sha256 pares sha256 DISCREPAN`; `anchor_root.sha256 DISCREPA`; `output_manifest.sha256` IDÉNTICO byte a byte |

Comandos usados desde el clon limpio:

```bash
sha256sum verification/anchor_root.sha256
# 12bca5b8...

git log -1 --format='%h %ad %s' --date=short -- verification/anchor_root.sha256
# 29c6772 2026-12-16 audit(numbers): cover suffixed numbers and re-anchor

git diff 29c6772..HEAD -- verification/anchor_root.sha256
# (vacío)

bash verification/fase0_anchor.sh --check
# ... audit_manifest.sha256   pares sha256 DISCREPAN
# ... anchor_root.sha256        DISCREPA de verification/anchor_root.sha256

python3 ~/.dsh/skills/diamond-method/tools/dgate.py check --root . --core
# G10 FAIL hash no coincide: docs/paper/main.tex
# G11 FAIL verification/anchor_root.sha256 DISCREPA del re-derivado
# PASS=9 FAIL=2 SKIP=0
```

El `X2` del `dgate check` completo está en PASS: la metadata ya dice v0.3.0 y
registra el DOI reservado; el `G4` también (1,332 claims). Es decir, la
documentación de release ha avanzado mientras el ancla sigue en el estado
v0.2.3; no se debe presentar la versión como sellada hasta el re-anclaje final.

## 2. Los 11 pares sellados

Orden del contrato (`verification/anchor_root.sha256` y `dgate.py`
`anchor.root_paths`), contraste contra el contenido commiteado del root actual.

| # | Pare sellado | ¿Cambia? | Motivo / commits desde el ancla |
|---:|---|---|---|
| 1 | `docs/paper/main.tex` | **SÍ** | Edición v0.3.0: lote editorial `a93d860`; wording de custodia de claves `c6e37fd`, `c33151c`; wording de verificación `ae0afc2`; retirada y restauración del recuento de 38 scripts `793c4d6`, `c14f982`. `+110/−38` líneas; el hash sellado (`21efaaf0…`) es el de v0.2.3 |
| 2 | `verification/output_manifest.txt` | NO | La lista cerrada de los 38 outputs no cambia: no hay scripts nuevos, retirados ni outputs distintos por la edición del paper |
| 3 | `verification/output_manifest.sha256` | NO | Se re-deriva byte a byte idéntico (`38 pares`); los hashes de outputs no se mueven |
| 4 | `verification/audit-gate.sh` | **SÍ** | `39e502f`: G3 exige ahora `COMPARED 38 DIFFERENCES 0` además de `DRIFT=0`; `2f5d0ed`: ajustes de comentarios de la guarda de conteos. El root sellado conserva la versión anterior (`612a4c5f…`) |
| 5 | `verification/fase0_anchor.sh` | NO | El generador no se ha tocado; que el root esté viejo es porque no se ha re-generado, no porque haya cambiado el generador |
| 6 | `verification/run_all.sh` | **SÍ** | `39e502f`: opción `--compare`/`--evidence-file`, emisión de `COMPARED 38 DIFFERENCES 0` y corrección del footgun que sobrescribía el manifiesto del repo (`55/−6` líneas) |
| 7 | `.github/workflows/audit-gate.yml` | NO | El workflow de CI no cambia; la nueva guarda G3 vive en `audit-gate.sh` |
| 8 | `docs/audit/claim-registry.csv` | **SÍ** | `7e3c3a3`: remap del registro v0.3.0 y cobertura numérica; `c14f982`: restauración del recuento de 38 scripts y su claim. Pasa de 1,286 a 1,332 claims (1,287 y 1,333 líneas con cabecera) |
| 9 | `docs/audit/numerical-verification.md` | NO | El F-log no se edita; siguen 22 entradas `F-`. El estado X3 se anota fuera del F-log (`flog-status.csv`) |
| 10 | `docs/audit/content-audit-pending.md` | **SÍ** | `2f5d0ed`: dos retoques de redacción del C-log (atribución del análisis independiente y párrafo de handoff). El conteo de `### C-` sigue en 50 |
| 11 | `verification/count_manifest.txt` | NO | Los conteos siguen siendo `F-log 22`, `C-log 50`, `scripts 38`; el número de filas del registro de claims no es una clave de este manifiesto |

### Hashes completos

Ancla commiteada (`anchor_root.sha256` en `32df2ab`):

```text
21efaaf021407fe7ac513d96e8e83c1fc5682e6c3d3105ea265d0a1d0f97812c  docs/paper/main.tex
492f3e4e1ca37032abb69c2e0284f44015addb89250e2afa19558346f6789f71  verification/output_manifest.txt
d46335f69539a82c9049cbb91f34c0c5be0221925563f4a1cdd65ac59b10a39e  verification/output_manifest.sha256
612a4c5f9d720d968c74d603df5125de56807b24d8a542930d6d3ca9213560b2  verification/audit-gate.sh
205130ab2c39756da4155138d78ea1094414dd445a6925137ea524caf0b47a17  verification/fase0_anchor.sh
0e6b5117a6d987a44cafc2c7c32772754294562af276e55f11f9ae3c24d67179  verification/run_all.sh
8c904a154f1c7e4b360adf651ba76320ba0275cdcfd337c9e8017c186152f1f6  .github/workflows/audit-gate.yml
084954554dba9e2bdefda1445d39a884c577fab7d1b84d58ffeec4e6730a396a  docs/audit/claim-registry.csv
4c43897a0a63fc32a5380289f39e076cc01d041dd86550ad81a118426090ad71  docs/audit/numerical-verification.md
bbed51de4675461082f305fc2ea2f9058f7d6678887b99cc7870de02002ba594  docs/audit/content-audit-pending.md
460f2f69e7a8652d992e23fda342bb8232b4cf3d47d533a16e17e9f8668eb85f  verification/count_manifest.txt
```

Hashes vivos en `32df2ab` (difieren `main.tex`, `audit-gate.sh`, `run_all.sh`,
`claim-registry.csv` y `content-audit-pending.md`; el resto coincide con el
ancla; se listan en el mismo orden):

```text
e8867dad4f8a31badbbf961dd5667214a0a625747b26403a5985abb548204772  docs/paper/main.tex
492f3e4e1ca37032abb69c2e0284f44015addb89250e2afa19558346f6789f71  verification/output_manifest.txt
d46335f69539a82c9049cbb91f34c0c5be0221925563f4a1cdd65ac59b10a39e  verification/output_manifest.sha256
14306fb5a846bf0c5342a948301c214fdadc386e7e6c2e5c0a3e55bb8724f124  verification/audit-gate.sh
205130ab2c39756da4155138d78ea1094414dd445a6925137ea524caf0b47a17  verification/fase0_anchor.sh
b390e728e600aea16050695a060e89a68e393f53499d3f1e229af60e97069672  verification/run_all.sh
8c904a154f1c7e4b360adf651ba76320ba0275cdcfd337c9e8017c186152f1f6  .github/workflows/audit-gate.yml
d3e5486fb864bc0d791699f11d1ef0676601979e32122ac4b542384ab84cfbf2  docs/audit/claim-registry.csv
4c43897a0a63fc32a5380289f39e076cc01d041dd86550ad81a118426090ad71  docs/audit/numerical-verification.md
60dcf12b0ac3e54178dcbdfaf5e3a3686c98c2c53c4ec17684427078fd12ae89  docs/audit/content-audit-pending.md
460f2f69e7a8652d992e23fda342bb8232b4cf3d47d533a16e17e9f8668eb85f  verification/count_manifest.txt
```

El root re-derivado `1148877e…` se obtuvo generando `output_manifest.sha256`,
`audit_manifest.sha256` y `anchor_root.sha256` en una copia desechable de
`32df2ab`; coincide con el cálculo directo de los 11 pares. No se commiteó.
Cualquier edición posterior de los 11 cambia ese valor; no es el root final,
solo el que corresponde a este estado.

## 3. Qué hacer

1. **No editar a mano** `anchor_root.sha256` ni `audit_manifest.sha256`.
   `output_manifest.sha256` y el root se generan con
   `bash verification/fase0_anchor.sh`; el `audit_manifest` es el que liga
   `main.tex` y el manifiesto de outputs con el HEAD. El root no se puede
   arreglar actualizando solo el fichero del root.
2. **Congelar los 11 pares** cuando Ilich cierre el contenido de v0.3.0. El
   re-anclaje pendiente es uno: estos cinco cambios y los que aún se cierren en
   el lote P5.
3. **Ejecutar el ancla final** exactamente como en
   [`2026-12-18-p5-release-plan.md`](2026-12-18-p5-release-plan.md) §3.2:

   ```bash
   cd /home/ilich/Escritorio/diamond-framework
   bash verification/fase0_anchor.sh
   bash verification/fase0_anchor.sh --check
   python3 ~/.dsh/skills/diamond-method/tools/dgate.py anchor --root . --check
   git add verification/output_manifest.sha256 \
           verification/audit_manifest.sha256 \
           verification/anchor_root.sha256
   git commit -m "release: seal v0.3.0 anchor"
   bash verification/audit-gate.sh
   python3 ~/.dsh/skills/diamond-method/tools/dgate.py check --root .
   ```

   No se ejecutó en este diagnóstico: el ancla debe ser el último acto de P5,
   no un root intermedio.
4. **Recibo OTS:** el `.ots` del árbol sigue atestiguando `9ed62b81…` (recibo
   `bb810cc1…`), no el root `12bca5b8…` ni el futuro root final. Al re-anclar,
   archivarlo en `verification/ots-history/` con el root que atestigua y sellar
   el root final; el `.ots` queda fuera del root. No se cita como verificado en
   Bitcoin mientras esté pendiente.
5. **Después del ancla** no debe tocarse ninguno de los 11. Si se toca, el
   root re-derivado deja de coincidir y hay que repetir ancla y OTS. El gate
   final debe volver a `PASS=11 FAIL=0`; hoy el estado es `9/2` por G10/G11, no
   por los otros nueve guards.

## 4. `releases/README.md` frente a `3849fda`

El diff pedido se generó con:

```bash
git diff 3849fda..HEAD -- docs/paper/releases/README.md \
  > docs/audit/evidence/2026-12-19-releases-readme-vs-3849fda.diff
```

- Fichero: `docs/audit/evidence/2026-12-19-releases-readme-vs-3849fda.diff`
  (24 líneas, 1,255 bytes; sha256
  `bd8e650bc507448c558d6a5f9a1e615fa2819f2d516eef13ed6f1c66a2f53b06`).
- `3849fda` es ancestro de `HEAD` (`32df2ab`); entre ambos hay 13 commits.
- El diff tiene **solo dos hunks y 3 líneas cambiadas**, todas dentro de la
  sección v0.3.0:
  1. `Files`: la línea de `diamond-framework-2026-12-18.pdf` pasa de
     `45 pages, 642603 bytes` a `46 pages, 642962 bytes`; el hash que sigue
     mostrando (`955a15…`) no cambia en el diff.
  2. `Publication status (v0.3.0)`: el bloque `Artifact` pasa de
     `45 pages, 642603 bytes, sha256 a9d440…` a
     `45 pages, 642761 bytes, sha256 ac9c56…`.
- **Entradas históricas intactas:** las filas de ficheros de v0.2.3 y
  anteriores, y toda la sección `Publication status (v0.2.3)` y siguientes,
  son idénticas byte a byte en `3849fda` y en `HEAD`. Verificado extrayendo del
  README de ambos commits los bloques y comparándolos:

  ```bash
  git show 3849fda:docs/paper/releases/README.md \
    | sed -n '/^- `diamond-framework-2026-10-29.pdf`/,/^The current artifact of record/p' \
    | sha256sum
  sed -n '/^- `diamond-framework-2026-10-29.pdf`/,/^The current artifact of record/p' \
    docs/paper/releases/README.md | sha256sum
  git show 3849fda:docs/paper/releases/README.md \
    | sed -n '/^## Publication status (v0.2.3)/,$p' | sha256sum
  sed -n '/^## Publication status (v0.2.3)/,$p' \
    docs/paper/releases/README.md | sha256sum
  ```

  ```text
  entradas históricas de Files (desde 2026-10-29 hasta "The current artifact"):
    bdaec83a77cd21f1c2b80b7798e495c23a4a21acd0b36266abf21d8ce97de864  (3849fda y HEAD)
  Publication status (v0.2.3) y siguientes:
    0d5398ce81d77398ad33f6c6a6cddbbda49042ad9bbd6ef8d2e1477177965958  (3849fda y HEAD)
  ```

  El diff no elimina ni reescribe ninguna entrada histórica; los cambios
  son únicamente de los hashes/páginas de la entrada v0.3.0.

### Hallazgo adicional (fuera del alcance de "históricas intactas")

En `32df2ab` las dos entradas v0.3.0 del README **no son coherentes entre sí**
ni con el PDF real del HEAD:

| Fuente | Páginas | Bytes | SHA-256 |
|---|---:|---:|---|
| PDF real `docs/paper/releases/diamond-framework-2026-12-18.pdf` (`pdfinfo`/`sha256sum`) | **46** | **642962** | `ac9c5612…` |
| Entrada `Files` del README | 46 | 642962 | `955a15…` (stale; es el PDF de `775a92c`) |
| Bloque `Publication status (v0.3.0)` | 45 | 642761 | `ac9c5612…` |
| `main.tex` real (`sha256sum`) | — | 172446 | `e8867dad…` |
| `main.tex` citado en el README | — | — | `dbb3a737…` (stale; es el `main.tex` de `775a92c`) |

El hash `955a15…` corresponde a un PDF intermedio (`775a92c`) y `dbb3a737…`
al `main.tex` de ese mismo commit; ninguno es el artefacto de `HEAD`. El
`Files` conserva además un hash que no se actualizó en los rebuilds de
`3849fda` → `ae0afc2` → `793c4d6` → `f0c2c94`; el bloque de
`Publication status` quedó con los valores del PDF de `793c4d6`
(`45/642761/ac9c56…`) y el `main.tex` de `775a92c` (`dbb3a737…`). Conviene corregir
`releases/README.md` (y las notas/errata que citen esos hashes) **antes** del
depósito, pero este diagnóstico no lo edita: el encargo es el diff y la
comprobación de las históricas, no el arreglo editorial. El README no está en
el ancla; corregirlo no mueve el root, pero dejar hashes falsos en la release sí
afecta la afirmación de artefacto.

## 5. Lo que no se hizo

No se tocaron los 11 pares ni el paper; no se regeneró el ancla, no se ejecutó
`ots stamp`, no se hizo commit de sellados ni push. La única ejecución del
generador de ancla que escribió fue en una copia temporal para comprobar el root
re-derivado. Las cifras y hashes de este documento corresponden a `32df2ab`; si
`HEAD` avanza, hay que repetir la tabla y el diff.

## Update — 2026-12-19 (after task-4)

The v0.3.0 README hash inconsistency found in section 4 was corrected in commit
`99266cd`: the `Files` entry now uses `ac9c5612…` (46 pages, 642962 bytes) and the
`Publication status` block uses the same values with source `e8867dad…`. Historical
rows remain byte-identical to `3849fda`. The regenerated diff is
`2026-12-19-releases-readme-vs-3849fda.diff`. The 11-pair delta in this report is
unchanged; at the current HEAD the README is not one of the 11 sealed pairs.

## Final anchor

After the report was written, the single v0.3.0 anchor was generated and verified:
root `1148877e…`, `audit_manifest` HEAD `d699df0`, commit `2affaf6`; OTS stamped with
four pending Bitcoin attestations. The 11-pair delta remains 5 changed / 6 unchanged.
