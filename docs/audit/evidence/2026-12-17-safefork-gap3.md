# Hueco 3 — `SafeForkTest` con RPC (2026-12-17)

**Estado:** ejecutado; `SafeForkTest` deja de ser un skip cuando hay RPC.
**Base:** `audit/gap01-numbers` `718eee6`.

## Comando

```bash
cd integrations/avalanche
FUJI_RPC_URL="$(cat ~/.config/avip/fuji_rpc.txt)" \
  forge test --match-path test/SafeFork.t.sol -vv
```

No se publica el valor de `FUJI_RPC_URL`. El test usa tres claves throwaway
(`vm.addr`) y un fork descartable; **no envía transacciones reales**.

## Resultado

```text
Ran 1 test for test/SafeFork.t.sol:SafeForkTest
[PASS] test_safe_twoOfThree_executesAndOneSignatureIsNotEnough() (gas: 468956)
Suite result: ok. 1 passed; 0 failed; 0 skipped; finished in 2.16s
```

- Fork: chain 43113 (Fuji); Safe determinista `0x434FAD575F6776C759dC62f9bB74799e6Cd5F638`; threshold 2 de 3; nonce 0→1 con dos firmas y sin avanzar con una.
- `forge` 1.5.1-stable; test completado en 2.16 s.
- Sin `FUJI_RPC_URL`, el `setUp` sigue haciendo `vm.skip(true)` y la suite offline
  muestra 1 skip; eso es el comportamiento documentado de B-9, no un fallo.

## Suite completa (16 suites)

Con el mismo RPC:

```text
Ran 16 test suites in 2.23s (6.89s CPU time): 355 tests passed, 0 failed, 0 skipped (355 total tests)
```

Sin RPC:

```text
Ran 16 test suites in 1.94s (5.66s CPU time): 354 tests passed, 0 failed, 1 skipped (355 total tests)
```

El único skip offline sigue siendo `SafeForkTest`; con RPC no queda ninguno.
Esto cierra B-9 sin modificar tests ni contratos.

## Lectura para cierre

- B-9 queda **ejecutado con RPC**: la política 2-de-3 del Safe funciona en la
  práctica; el skip offline es explícito y no oculta un test rojo.
- No cambia ningún contrato, test ni archivo sellado; no hay tx nuevas.
- El RPC sigue siendo un insumo local; no se versiona.
