# T1 — Identity, key sale and Sybil resistance: a threat model for the first deployment

**Status:** threat-model draft; no protocol change; no new claim in the paper.
**Last reviewed:** 2026-12-22
**Related:** [research agenda T1](README.md#t1--identity-and-sybil-resistance-the-first-market) · [roadmap W2](../roadmap.md#w2--realistic-multi-validator-avalanche-l1-trl-5-gate) · [paper §1/§10.2](../paper/main.tex)

## 1. What the protocol assumes (and does not provide)

The paper is explicit:

- Non-transferability applies to the **reputation state**, not to the validator's identity. Selling a signing key would transfer the reputation-weighted income stream even though the token itself cannot be transferred ([main.tex §1](../paper/main.tex), [§10.2](../paper/main.tex)).
- The protocol assumes an **identity layer** that makes an identity persistent and costly to recreate; it does not provide that layer. A secondary market for identities or keys is outside the model.
- In the adversary model, a Sybil adversary that controls validators on a source chain pays the marginal cost of those validators, not the market cost; the protocol **assumes the adversary does not control the source chains** ([main.tex §10.2](../paper/main.tex)).
- The admission circuit binds a leaf to a validator address, so a proof cannot be replayed for another address. It does **not** certify that the address is a distinct human/institution, nor that the key was not sold, nor that the reputation was not acquired through a seller.

Therefore: the protocol's non-transferability and Sybil claims are **conditional on an external identity/key-custody layer**. That is a scope boundary, not a bug to hide; it is also the first design question for any real deployment.

## 2. Assets, actors and capabilities

| Actor | Capability | Goal | What the protocol does / does not do |
|---|---|---|---|
| Operator (honest) | Runs a validator, holds a key, accumulates reputation | Lower stake for the same admission; preserve future income | Pays the discounted stake; keeps the key; benefits from history |
| Key seller | Sells a signing key after building history | Monetise reputation without transferring the token | The buyer gets the address's history and future income; the protocol has no key-sale detector |
| Sybil operator | Creates many identities/validators | Capture admission discounts or influence | Pays the source-chain cost to build history; the model assumes the adversary does not control the source chains |
| Source-chain attacker | Controls validators/events on the source chain | Forge or capture reputation | Outside the adversary model; the market-cost argument fails if the attacker controls the source |
| Colluding validator set | Coordinates on a collaboration graph | Avoid detection / share stake | Detector is not connected to sanctions; heavy-tail FPR is a known failure (F-019–F-021) |
| Privileged roles | sequencer, guardian, slashAuthority, notifier | Publish roots, rotate roles, authorise slash | Trust assumptions, not eliminated; see [README trust assumptions](../../README.md#trust-assumptions-in-v1) |
| State/non-rational actor | Not profit-maximising | Undermine the protocol | Explicitly outside the model; slashing does not deter it |

## 3. The key-sale problem, stated precisely

Let `C_R(R)` be the admission discount earned by an address with reputation `R`, and let `S_f` be the stake the address must post. The protocol's economic claim is that destroying `R` loses future income, so the operator has an incentive not to misbehave. A key sale breaks the link between the **operator who behaves** and the **address that holds the history**:

- The seller receives a price for the key; the buyer receives the future income stream and the admission discount.
- After the sale, the protocol cannot distinguish the buyer from the seller; the address's history remains valid.
- The seller can recreate a fresh identity only by rebuilding history (costly if the identity layer/history is costly); the buyer's outside option and the market price determine whether the trade happens.

This does **not** prove a key-sale market exists or is liquid; it identifies the assumption and the measurement needed. The paper does not model it and states it as a limitation; it should not be presented as solved by non-transferability alone.

## 4. Deployment profiles (hypothesis to test)

| Profile | Identity / admission | Sybil cost | Key-sale risk | Fit for v0.3.1 research |
|---|---|---|---|---|
| Open permissionless L1 with anonymous keys | Anyone can validate; identity is a key | Source-chain/history cost; cheap identities possible | High; buyer gets full history | Weakest fit; requires an identity solution not in scope |
| Semi-permissioned L1 | Known operators; permissioned admission; identity vetted by the L1 | Institutional/legal cost; not purely anonymous | Lower, but key custody and operator changes still matter | **Most plausible first deployment**, as a hypothesis |
| Institutional/consortium L1 | Named institutions, contractual identity, audited custody | High and explicit | Lower; key custody/rotation still matters | Good for controlled pilots, not a permissionless claim |
| Pure PoS or DPoS baseline | Capital or delegated weight | Capital cost; delegation liquid | No reputation state | Comparison baseline |

The suggestion that a semi-permissioned/institutional L1 is the best first market is a **go-to-market hypothesis**, not a result. It must be tested against an open-network design before being presented as a solution.

## 5. Threat-model questions and experiments

1. **Identity cost:** what does it cost to create a persistent identity and accumulate the history required for a given `C_R`? Compare with the capital discount and with a pure-PoS bond. Without real data this is a parameterised model, not a result.
2. **Key sale:** if a key with history `R` is sold at price `P`, what is the buyer's payoff? Does the seller's ability to recreate a fresh address alter the discount? What monitoring (key rotation, attestations, custody) would be needed, and who performs it?
3. **Source-chain control:** if the adversary controls a fraction of source-chain validators, the market-cost argument fails. What is the minimum source-chain security assumption? Is it stated in the deployment's trust model?
4. **Operator identity:** can the L1 distinguish an operator from a key? What happens when an operator rotates keys, merges, or exits? A validator identity is not a key.
5. **Sybil measurement:** in a permissioned/institutional pilot, measure operator count, key rotation, delegation, and concentration; in an open network, estimate the cost of buying/building history. Report the assumptions.
6. **Privacy/regulatory:** identity may require KYC-like vetting or legal agreements; that changes the trust model and must be declared, not hidden.

**Exit criterion for T1:** a written threat model with explicit assumptions, one chosen deployment profile (or a comparison), and a test/metric plan that can falsify the claim that reliable operators without balance sheets are helped without opening a Sybil/key-sale hole.

## 6. Non-claims

- “Sybil resistance is solved” — false; the identity layer is assumed.
- “Reputation cannot be transferred” — only the reputation state; a signing key sale transfers the income stream.
- “Semi-permissioned is the answer” — a hypothesis; not a paper result.
- “The source chain is trusted” — an explicit assumption; state it wherever the economics is invoked.
