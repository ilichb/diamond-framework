# Hueco 2 — determinismo G3 (35/38)

**Estado:** auditado; **opción 1 aplicada** (declaración en `verification/README.md`
y `open-items.md`) y **opción 2 ejecutada el 2026-12-17** (`run_all.sh --compare`,
38/38, `COMPARED 38 DIFFERENCES 0`, G3 exige cobertura 38). Re-anclaje pendiente P5. Sin editar `fase1_determinism_evidence.txt`,
`run_all.sh`, `audit-gate.sh` ni archivos sellados.
**Base:** `audit/gap01-numbers` `297f55e`; clon temporal `/tmp/gap01-clean`.

## Qué dice el estado actual

- 38 scripts catalogados; 38 `EXIT 0` en `verification/fase1_determinism_evidence.txt`.
- `verification/baseline_verified/` contiene las 38 salidas.
- El log byte-a-byte contiene tres veces `COMPARED 35 DIFFERENCES 0`; **faltan 3**
  de las 38: `m05_attack_model.py`, `read_fuji_gas.py`, `measure_block_time.py`.
- `G3` solo cuenta `DRIFT`; con 0 líneas DRIFT pasa aunque la cobertura sea 35/38.
- `verification/README.md:152-160` ya lo declara; la reproducción 2026-11-02 con
  `requirements.lock` comparó las 38 con `cmp` (0 diferencias), documentada en
  `docs/audit/execution-r6-2026-11-02.md:118-130`.

## Comprobación 2026-12-17 (solo las 3 que faltan)

En `/tmp/gap01-clean`:

```bash
for rel in mechanism/m05_attack_model.py fuji/read_fuji_gas.py fuji/measure_block_time.py; do
  python3 "verification/$rel" > "/tmp/det3/$(basename "${rel%.py}")_output.txt" 2>&1
done
for stem in m05_attack_model read_fuji_gas measure_block_time; do
  cmp -s "/tmp/det3/${stem}_output.txt" "verification/baseline_verified/${stem}_output.txt" \
    && echo "MATCH $stem"
done
```

Resultado:

```text
MATCH m05_attack_model
MATCH read_fuji_gas
MATCH measure_block_time
```

Los tres scripts terminaron con exit 0 y las tres salidas son byte-idénticas a
las selladas (SHA-256 iguales; ver más abajo). No hay drift.

## Conclusión del hueco 2

- **No es un fallo de determinismo**: las 3 salidas no comparadas reproducen
  exactamente. La cobertura 35/38 es una limitación del **arnés/log histórico**
  (`run_all.sh` no emite las comparaciones; las tres líneas `COMPARED 35`
  preceden a los scripts añadidos después).
- **No se ejecutó la suite completa de 38** en este pase (el plan pide no
  relanzar los ~35 min completos sin decisión); las 35 comparaciones históricas
  siguen siendo el registro vigente y las 3 faltantes se comprobaron hoy.
- **Cierre posible con dos opciones:**

  1. **Declaración (clase A):** dejar constancia de 35/38 + reproducción de las 3
     y mantener `G3` como guarda de drift; actualizar `verification/README.md`
     y `open-items.md` si Ilich lo aprueba. No requiere re-anclaje.
  2. **Cierre de cobertura (clase B, P5):** actualizar el arnés/log para emitir
     `COMPARED 38` (o una comprobación equivalente) y que `G3` exija cobertura
     mínima, no solo `DRIFT=0`; toca `run_all.sh`/`audit-gate.sh` y va con el
     re-anclaje único de P5. Es la opción que evita que “0 DRIFT” siga siendo
     compatible con 35/38.

Recomendación: **opción 1 ahora + opción 2 en P5**, sin editar sellados en este
pase. No hay discrepancia ni drift que resolver; la decisión pendiente es si
`G3` debe exigir cobertura de 38 en el gate sellado.

## SHA-256 de las tres salidas

```text
m05_attack_model: 0930373c097fef624274dada35298ecd44624b5787cc23228ee3beaebc13a286  (baseline == rerun: True)
read_fuji_gas: 3fb8ee4dd53585d2841246bb68e2b8805852315fcc6550eaef235a9d70512e52  (baseline == rerun: True)
measure_block_time: 0f9520e9747016de1adaa8ec753ef4810ab4a054265a39d9910002e3ef738865  (baseline == rerun: True)
```
