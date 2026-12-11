# AGENTS.md — Diamond Framework

## Regla 9 — push gate

Antes de cualquier `git push` al proyecto afectado:

```bash
cd integrations/avalanche
forge fmt --check
forge build
forge test
```

Capturar la salida (tail) en la evidencia. Si cualquiera falla, no hay push.
Esto aplica también a ramas que solo cambian comentarios o documentación: la
metadata de Solidity puede cambiar aunque la lógica no.
