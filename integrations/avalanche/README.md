# Avalanche integration — local build

`forge-std` is not a git submodule. `benchmarks/.gitignore:1` ignores
`benchmarks/lib/`, and `foundry.toml` remaps `forge-std/` to
`benchmarks/lib/forge-std`. A clean checkout therefore needs the pinned
bootstrap before `forge build`:

```bash
cd integrations/avalanche
./scripts/bootstrap-forge-std.sh
forge build
forge test
```

The script pins `forge-std` `v1.16.2` at
`bf647bd6046f2f7da30d0c2bf435e5c76a780c1b`, and fails if the checkout is not at
that SHA. CI runs the same script, so local and CI do not drift.

The dependency is deliberately outside Git; this README and the script are the
reproducible entry point.
