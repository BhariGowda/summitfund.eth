# SummitFund

![Network](https://img.shields.io/badge/network-Avalanche-E84142)
![Solidity](https://img.shields.io/badge/solidity-0.8.20-363636)
![Status](https://img.shields.io/badge/status-pre--launch-orange)
![CI](https://github.com/BhariGowda/summitfund.eth/actions/workflows/ci.yml/badge.svg)

Decentralized crowdfunding on Avalanche, built to fund an Everest summit attempt. Funds are held by a smart contract. They go to the creator only if the goal is met, and every contributor can take their money back if it is not.

> **No official contract address exists yet.** It will be published here and on [@gowdabhari](https://twitter.com/gowdabhari). Do not send funds to any other address.

| Goal | Cap per address | Duration | Tokens | Admin keys |
|---|---|---|---|---|
| $69,000 | $6.90 | 69 days | USDC and USDT | None |

## What protects contributors

- **All or nothing.** If the goal is missed, every contributor can claim a full refund of exactly the tokens they sent. The creator gets nothing.
- **No admin keys.** No pause function, no upgrade path and no owner who can change the rules. The deployed code is final.
- **The creator is locked out until the end.** Withdrawal works only after the deadline, and only if the goal was reached.
- **No oracle.** Only USDC and USDT are accepted, so there is no price feed to manipulate.
- **A frozen token cannot trap the other.** Each token is paid out separately. If one issuer freezes an address, the other token still goes through, and the failed amount can be claimed later.
- **Public review.** The self-review is logged in the [audit log](docs/EVERESTORBUST_AUDIT_LOG.md). An independent audit is planned before mainnet.

## How it works

```mermaid
flowchart TD
    A["Contribute USDC or USDT"] --> B{"Deadline reached"}
    B -->|"Goal met"| C["Creator calls withdraw"]
    B -->|"Goal missed"| D["Every contributor calls refund"]
```

1. **Contribute.** Send USDC or USDT to `contribute()`. If your amount is more than your remaining cap or the remaining goal, it is clamped, so you are never charged more than you are allowed to give.
2. **Goal reached.** Contributions close automatically. After the deadline, the creator calls `withdraw()` to collect the funds.
3. **Goal missed.** After the deadline, each contributor calls `refund()` and gets back exactly what they put in.

## The climb

I'm working toward Mount Everest one peak at a time. It is a multi-year physical project.

| Peak | Height | Status |
|---|---|---|
| Mera Peak | 6,476 m | Summited, November 2026 |
| Himlung Himal | 7,126 m | Planned, October 2027 |
| Manaslu | 8,163 m | Autumn 2028 or 2029, subject to readiness |
| Everest | 8,848.86 m | Future objective, no rushed deadline |

Only the Everest expedition is crowdfunded. Mera Peak is complete, and Himlung Himal and Manaslu are self-funded and not part of this campaign. The goal is $69,000, which at $6.90 per address means at least 10,000 people. No bank, no Kickstarter, no middleman. Campaign dates will be announced here before launch.

Evidence for the Mera Peak ascent: [summit photo and NMA certificate](docs/evidence/README.md).

<!-- Personal story goes here -->

[Follow the climb](https://twitter.com/gowdabhari)

<!-- Use of funds goes here, with the real expedition cost breakdown -->

## Campaign rules

| Parameter | Value |
|---|---|
| Goal | $69,000 |
| Cap per address | $6.90 in total, across both tokens |
| Minimum contribution | $1.00 per transaction (a final top-up clamped by the cap or the goal can be smaller) |
| Duration | 69 days from the start date |
| Start date | Set at deployment, announced before launch |
| Accepted tokens | USDC and USDT (6 decimals) |
| Network | Avalanche C-Chain |
| Price oracle | None |
| Admin keys | None |

## Status

Pre-launch. The contract is written and tested and has been through several internal review passes. It is not deployed.

- [x] Contract written, with unit and fuzz tests
- [x] Internal review passes, findings logged and fixed
- [ ] Fuji testnet deployment with a full contribute, refund and withdraw cycle
- [ ] Independent third-party audit
- [ ] Mainnet deployment, official address published here
- [ ] Campaign opens

## FAQ

<details>
<summary><b>What happens if the goal is not met?</b></summary>

After the deadline, each contributor calls `refund()` and gets back exactly the tokens they sent. The creator receives nothing.

</details>

<details>
<summary><b>Why is each address capped at $6.90?</b></summary>

It keeps this a community fundraise. No single address can give more than $6.90, so reaching $69,000 takes at least 10,000 people.

</details>

<details>
<summary><b>Can the creator take the money early?</b></summary>

No. `withdraw()` works only after the deadline, only if the goal was reached, and only once. There is no other way to move the funds.

</details>

<details>
<summary><b>What if USDC or USDT freezes an address?</b></summary>

Each token is sent in its own transfer, so a freeze on one does not block the other. A transfer that fails is recorded, and the amount can be claimed later with `claimStuck()`.

</details>

<details>
<summary><b>How do I know I am using the real contract?</b></summary>

The official address will be published only in this README and on [@gowdabhari](https://twitter.com/gowdabhari). Do not trust an address from anywhere else, including replies and direct messages.

</details>

<details>
<summary><b>Can I send tokens straight to the contract address?</b></summary>

No. Always use `contribute()`. Tokens sent directly are not credited to you and cannot be refunded.

</details>

<details>
<summary><b>Is it audited?</b></summary>

Not yet by a third party. The self-review is public in the [audit log](docs/EVERESTORBUST_AUDIT_LOG.md), and an independent audit will be completed before any mainnet deployment.

</details>

<details>
<summary><b>When does the campaign open?</b></summary>

The climb is a multi-year project, so there is no date yet. The start date is set at deployment and will be announced here first.

</details>

## Security

Eight defects (D-01 to D-08) and six pre-audit findings (F-01 to F-06) have been logged, each with its fix or status. See [docs/EVERESTORBUST_AUDIT_LOG.md](docs/EVERESTORBUST_AUDIT_LOG.md). This is a self-review and does not replace an independent audit.

## Documentation

- [Architecture](docs/ARCHITECTURE.md): design decisions and contract relationships
- [EverestOrBust audit log](docs/EVERESTORBUST_AUDIT_LOG.md): defects and findings
- [Security checklist](docs/AUDIT.md): general audit checklist for the repo
- [Deployment](docs/DEPLOYMENT.md): deployment parameters and steps
- [Coverage](docs/COVERAGE.md) and [Slither report](docs/SLITHER.md)
- [Changelog](CHANGELOG.md)

<details>
<summary><b>For developers</b></summary>

### Contracts

| Contract | Purpose |
|---|---|
| `EverestOrBust.sol` | The campaign contract described above. Independent of the contracts below. |
| `CrowdFund.sol` | General-purpose all-or-nothing escrow for ETH or any ERC20 token. |
| `CrowdFundFactory.sol` | CREATE2 deployer with predictable addresses and per-creator campaign tracking. |
| `MilestoneCrowdFund.sol` | Milestone-based fund release with contributor voting. |

The last three are standalone and are not used by the Everest campaign.

### Build and test

```bash
forge install
forge build
forge test
```

Unit and fuzz tests cover EverestOrBust, including boundary, fee-on-transfer, blacklist and reentrancy cases. Every custom error has an explicit revert test.

</details>
