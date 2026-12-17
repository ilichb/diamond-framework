# X1 — índice de digests del archivo privado

**Decisión:** DEC-11 (2026-12-17). **Clase A**, documento no sellado.

El archivo privado de metodología vive fuera del repo. Este índice publica
solo `path`, `sha256` y `bytes` de sus 21 archivos (17 de sesiones —15 actas
`S-*.md` más `README.md` y `_TEMPLATE.md`— y 4 documentos de metodología);
no publica el contenido.

- **Raíz del manifiesto** (SHA-256 de las líneas `path:sha256`):
  `c5afcae5f9270545edc3286eca7c1448c9ac9df0fa14f5c5e98a1c84b6c7e034`
- **Tamaño total:** 122,604 bytes.
- **Límite:** el gate valida la forma del índice (cabecera, hashes de 64 hex,
  rutas únicas, bytes positivos); **no puede verificar el contenido del archivo
  privado**. Debe imprimir «índice solamente; contenido no verificable».
- **Procedimiento al crear una sesión:** añadir su fila al CSV, recalcular la
  raíz del manifiesto y anotar la nueva raíz en el siguiente lote de anclaje.
  No se añade contenido de sesiones al repo.
- **Verificación local:** quien tenga el archivo privado puede recalcular
  `sha256` por fila y la raíz del manifiesto.
