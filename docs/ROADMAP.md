# SummitFund Roadmap and Design Notes

> Status: ideas only. Nothing in this document is built, deployed or audited.
> It is not part of EverestOrBust. EverestOrBust has no yield, privacy, token or governance features, and it will not gain them.

## How this relates to EverestOrBust

EverestOrBust is the first campaign: a single, minimal, all-or-nothing contract on Avalanche C-Chain (USDC and USDT, no admin, no oracle). It is deliberately small because it will hold real money.

The SummitFund protocol is a separate, larger project with its own contracts and its own audit. The current plan is Ethereum first, then Arbitrum and BNB Chain. Avalanche is used only for the Himalaya expedition campaign. The chain order is a plan, not a commitment.

## Goal

General-purpose fundraising for ambitious goals: expeditions, startups, personal goals and more. A creator sets a goal and a deadline (up to 365 days is the current idea). If the goal is met by the deadline the creator can withdraw. If not, contributors get their money back.

## Principles carried over from EverestOrBust

- All-or-nothing, enforced on-chain.
- No admin keys and no oracle deciding the outcome.
- Pull-based refunds, so no one's payout depends on anyone else's.
- Each token handled in isolation, so a frozen or misbehaving token cannot trap the others.
- Every claim backed by tests: unit, fuzz, invariant and mutation checks, with findings recorded in an audit log.

## Planned modules

Each module should be separable so it can be reviewed and audited on its own.

### 1. Campaign core

Campaign creation, goal, deadline, contributions, and success and failure settlement. Chain-independent logic where possible.

### 2. Contribution modes

Each contributor chooses how their money takes part:

- Standard: a plain contribution.
- Yield: the contribution earns yield while the campaign runs.
- Private: identity and amount are protected (see Privacy). Research stage.

### 3. Yield

- Principal is tracked separately from yield.
- On success the creator receives principal and the contributor receives their yield. On failure the contributor receives principal and yield.
- Conservative, liquid lending strategies only. No leverage, looping or speculative positions.
- Never advertised as guaranteed. Losses, depegs and liquidity shortages are real risks.
- Open: who bears a loss, what happens if the strategy cannot return funds at settlement, which strategies are allowed, and any protocol fee.

### 4. Privacy

- Goal: hide contributor identity and individual amounts from the public and from the creator, while campaign progress stays public.
- Research areas: commitments, nullifiers, shielded pools and zero-knowledge proofs. Transaction timing, relayers and public entry points can leak information, so the whole flow has to be designed, not just the contract.
- Open: how privacy works with per-contributor caps and with yield accounting, and what the legal position is in different places.

### 5. Community review

- Idea: a review window before a campaign opens. Anyone can challenge it for a stated reason such as fraud, misrepresentation or impersonation, with evidence and a bond.
- Challenged campaigns go to a community decision. The creator can appeal once.
- Governance decides whether a campaign may start. It never has access to contributed funds.
- Open: who votes, how voting power works, quorum, and how to resist capture and spam.

### 6. Post-quantum readiness

- Keep signature and authorization logic modular so it can change as chains migrate.
- Do not ship experimental post-quantum schemes. Wait for mature standards and audited implementations.

## Open questions

- Loss allocation and settlement liquidity for yield campaigns.
- Campaign eligibility policy: open creation does not mean every purpose is allowed.
- Verifying creators and beneficiaries, and what happens if a funded project is cancelled.
- What happens when a stablecoin depegs or freezes funds.
- Legal and regulatory requirements for fundraising and for yield in each jurisdiction.
- Support for ETH and other tokens, which needs an approved-asset list and per-asset accounting.
- Fee model, frontend and indexing design.

## Order of work

1. Finish and ship the flagship: testnet deployment, mainnet fork check of the real tokens, independent audit, mainnet.
2. Write the protocol design specification.
3. Build a prototype and test it the same way as the flagship.
4. Independent audit before any real funds.

No token, fee model or launch date has been decided.
