# Anclaje de etiquetas — revisión manual de muestra (conjunto principal)

**Clase A.** Solo se aplicó al conjunto principal. El resto de tokens de ≤2
cifras queda como «registrado, no verificado mecánicamente».

- **Método:** `tools/label_anchor_suggest.py` compara palabras de la línea del
  paper con las líneas de salida candidatas; la muestra se fijó con semilla
  `20261217` (20 filas) y se revisó a mano; se rechazó todo anclaje sin etiqueta
  en la línea de la salida.
- **Resultado:** de las 20 filas de muestra, **5** quedaron ancladas y aceptadas:
  `1019` (`k=3`), `1031` (`m=40`), `1037` (`m=40`), `1089` (`m=40`),
  `1254` (`N_EPOCHS`).
- **15 de la muestra** quedaron en `needs_label` por no tener etiqueta en la
  línea de salida: `583, 585, 587, 591, 594, 637, 753, 1131, 1140, 1143, 1144,
  1154, 1196, 1237, 1305`.
- **No revisadas:** 63 filas restantes de las 83 iniciales; se dejan como
  `needs_label` (residuo declarado). No se fuerza ninguna.
- **Dudosas:** las 15 anteriores y todas las que no tenían línea candidata; no
  se anclaron.
- Tras esta revisión el conjunto principal queda en **201/355** literal+redondeo
  y **154** pendientes (78 `needs_label`, 36 `no_match`, 13 `ambiguous`,
  27 `uncheckable`).
