# M4d constraint count (installed admission circuit)

**Constraints:** 4827. **Command:** `src/zk/scripts/m4d_fixture.sh` (binary + `forge fmt`; stderr capture).

- fixture before: `172da317f2e95e315dc44472a640224da6b1a3d697cecd93e462a2440cf9a9e4`
- fixture after:  `172da317f2e95e315dc44472a640224da6b1a3d697cecd93e462a2440cf9a9e4`
- fixture unchanged: **True**

Source: the emitter in `src/zk/src/m4d_fixture.rs` prints the circuit cost; this is the count of the circuit installed by the registry, not V3's 94,438.

```text
  constraints              : 4827
  setup / prove            : 427.675191ms / 321.040224ms
```
