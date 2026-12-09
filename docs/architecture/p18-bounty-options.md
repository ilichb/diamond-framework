# P-18 — bounty payment options (design note, no code)

**Status:** design note, 2026-12-09. No contract change, no amount, no reporter
identity, no code. P-18 remains open.

## What is missing

`B` is a model parameter in `main.tex` §7.3. The delivered data layer adjudicates and
reports `Verdict::Fraud`; the manager slashes the whole stake; the vault sends the
whole debit to a constructor-fixed `IFundSink`. No path can pay an honest reporter.
The paper names no reporter address, no token amount, no window and no bond.

## Funding options

| Option | Source | Advantage | Cost / open question |
|---|---|---|---|
| F1 | Split the slashed stake | self-funded; no treasury | needs reporter identity, cap and replay rules; reduces sink proceeds |
| F2 | Pre-funded treasury | predictable B | a funder must exist; insolvency risk |
| F3 | Accumulated `F_0*` fee pool | protocol-aligned | fees are per epoch; pool may be small; accounting |
| F4 | Token emission | no upfront capital | inflation; not in the protocol; governance |

## Recipient and process options

- **Pull claim:** authority records `(offender, amount, reporter, reason)`; reporter
  calls `claim(reason)`.
- **Push on slash:** `slash(validator, reporter, bounty, reason)` pays atomically;
  larger ABI and more trust in the authority.
- **Bonded challenge:** reporter posts a bond, paid only if the fraud is confirmed.

Every option needs: an on-chain reporter identity, replay protection, a rule for
multiple reporters, and a cap `B <= slashed amount`.

## Dependency

The decision chain is:

```text
(c2) self-certifying delta set  →  (b) challenge game  →  P-18 payment route
```

- If **c2** is chosen, no bounty and no window are needed; P-18 is not on the path.
- If **b** is chosen, P-18 is required: a challenge without a payment route detects
  fraud but does not reward the detector.
- `P-12(a)` and the codec field bound are upstream fixes and do not choose this path.

**No code is added until the owner chooses the mechanism and the funding source.**
