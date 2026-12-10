# Avalanche integration — local build

`forge-std` is a pinned Git submodule at
`benchmarks/lib/forge-std`, commit
`bf647bd6046f2f7da30d0c2bf435e5c76a780c1b` (`v1.16.2`). A clean checkout needs:

```bash
git submodule update --init --recursive
cd integrations/avalanche
forge build
forge test
```

The submodule path is intentionally outside the regular tree: the parent
`benchmarks/.gitignore` ignores `lib/`, but Git tracks the submodule gitlink and
`.gitmodules` explicitly. CI initializes the same submodule, so local and CI do
not drift.
