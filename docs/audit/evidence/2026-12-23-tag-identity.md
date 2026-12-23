# v0.3.1 tag identity and deposit fidelity (verified 2026-12-23)

**Scope:** no changes; verification of the tag re-point, CI run, anchor base and deposit bytes.

| Item | Value |
|---|---|
| Tag object | `fe3fe189ff6bcb9ee481f18c16e512fbe6aea343` (annotated) |
| Tag commit | `0bc56a12c564d0ae14bf2683764e3a98d3639e9f` |
| Previous tag object / commit | `e47eb0b` / merge `2895c72` |
| Final tag CI | run **`50964241971`**, head `0bc56a1`, push `v0.3.1`, success |
| Previous tag CI | run `50890799088`, head `2895c72`, success |
| Final anchor root | `a1d9a9a3a93da56d1737556e76762bd6eeadde76b48e880911838d343f0e4743` (R-24) |
| Anchor commit | **`3ee2b95`** (not `d8a9a86`, which has root `09e032d1…`) |
| PDF md5 at tag | `3ca4d473aa05fe6d4153f496bfa4531d` (matches deposit note) |
| main.tex md5 at tag | `8e7910ee892e8600d37a50f0d0eba4e1` (matches deposit note) |

## Checks

```text
git diff 2895c72 0bc56a1 -- docs/paper/main.tex 'docs/paper/releases/*.pdf'   # empty
git diff 3ee2b95 0bc56a1 -- <11 files in verification/anchor_root.sha256>       # empty
md5sum at tag: PDF 3ca4d473…, main.tex 8e7910ee…
```

- The 11 anchor files are unchanged between the final anchor commit `3ee2b95` and the tag commit `0bc56a1`.
- `docs/audit/anchor-receipts.md` R-24 (line 1871) already records `0bc56a1`/`fe3fe18` and CI `50964241971`. The following line (“`dfb8eef`/siguiente commit”) describes the first re-point and is stale; the final values above supersede it. The old tag run `50890799088` belongs to `2895c72`, not the final tag.
- `docs/audit/evidence/2026-12-22-v0.3.1-range-review.md` is corrected accordingly (961 lines of `main.tex` diff; 8 binary exclusions; B-1…B-7 vs RV-1…RV-7/S1/S2).
