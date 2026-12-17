# Hueco 2 — opción 2 para P5 (cobertura de G3)

**Estado:** **implementado en la rama el 2026-12-17**; falta el re-anclaje
único de P5. La corrida completa dio `COMPARED 38 DIFFERENCES 0`, 38/38 salidas
idénticas; G3 ya exige cobertura 38. `run_all.sh` no sobrescribe
`verification/output_manifest.txt` cuando `OUT_DIR` es externo. La evidencia
está en `verification/fase1_determinism_evidence.txt`.

## Objetivo

Que `G3` no pueda pasar con `DRIFT=0` si la comparación no cubre las 38
salidas. Hoy el log histórico dice `COMPARED 35`; las 3 salidas restantes se
comprobaron el 2026-12-17 (0 diferencias) pero el gate no exige cobertura.

## Cambios propuestos (clase B, P5)

1. **`verification/run_all.sh`**
   - Añadir opción `--compare <ref_dir>` (y `--evidence-file <path>`): al
     terminar cada script, `cmp -s` contra `<ref_dir>/<stem>_output.txt`; emitir
     `DRIFT <stem>` si difiere y, al final,
     `COMPARED 38 DIFFERENCES <n>`.
   - No copiar `output_manifest.txt` al repo cuando `OUT_DIR` no es el default;
     corregir el footgun ya documentado en
     `docs/audit/execution-r6-2026-11-02.md:118-130` (hoy una corrida a
     `/var/tmp` sobrescribe `verification/output_manifest.txt`).
   - Mantener `--resume` y el formato actual de `manifest.txt`.

2. **`verification/fase1_determinism_evidence.txt`**
   - Conservar las líneas históricas `EXIT 0` y `COMPARED 35` (no reescribir el
     pasado).
   - Añadir, en la corrida de P5, un bloque fechado:
     ```text
     # --- P5: comparación byte a byte de las 38 salidas ---
     COMPARED 38 DIFFERENCES 0
     ```
     (o el número real de diferencias, sin teclearlo).

3. **`verification/audit-gate.sh` (G3)**
   - Mantener `DRIFT=0`.
   - Exigir además `COMPARED 38 DIFFERENCES 0` en `${EVID}`; si falta, `FAIL`
     por cobertura incompleta. El mensaje debe distinguir «sin DRIFT pero
     cobertura 35/38» de «38/38 con DRIFT=0».
   - No contar `COMPARED 35` como cobertura de 38.
   - Actualizar el comentario de la guarda y `verification/README.md` para que
     la definición de G3 diga cobertura 38.

4. **`dgate` / CI**
   - Si `dgate` mantiene una copia de G3/G1–G11, alinear el espejo y ejecutar
     `dgate selftest`; añadir una mutación de selftest que quite
     `COMPARED 38` y espere `G3 FAIL`.
   - Repetir `bash verification/audit-gate.sh` en un clon limpio.

## Pruebas de aceptación en P5

```bash
# 1) referencia limpia
git clone <repo> /tmp/p5-det && cd /tmp/p5-det
# 2) corrida completa ~35 min, comparando contra baseline_verified
bash verification/run_all.sh --compare verification/baseline_verified /tmp/p5-det-run
# esperado: 38 EXIT 0; COMPARED 38 DIFFERENCES 0; 0 líneas DRIFT
# 3) gate
bash verification/audit-gate.sh   # G3 PASS con cobertura 38; PASS=11 FAIL=0
# 4) negativo: una salida alterada debe producir DRIFT y G3 FAIL
#    (en copia temporal; no en el repo)
```

## Orden y custodia

- Un solo lote P5: cambios de `run_all.sh`, `audit-gate.sh`, bloque de
  evidencia, README y `output_manifest` (si cambia), más la regeneración del
  registro y el anclaje/OTS único.
- No se ancla por separado este plan.
- Si la corrida de 38 no se puede hacer en P5, la alternativa es aceptar por
  escrito la declaración de la opción 1; pero el gate no puede presentarse como
  cobertura 38.

## Referencias

- `verification/README.md` (sección Reproducibility, actualizada en opción 1).
- `docs/audit/evidence/2026-12-17-determinism-gap2.md` (comprobación de las 3).
- `docs/audit/execution-r6-2026-11-02.md:118-130` (reproducción 38 con cmp y footgun).
- `verification/fase1_determinism_evidence.txt` (3 × `COMPARED 35`).
