# SummitFund

Decentralized crowdfunding on Avalanche, built to fund an Everest summit attempt. Funds are held by a smart contract. They go to the creator only if the goal is met, and every contributor can take their money back if it is not.

## The climb

I'm working toward Mount Everest one peak at a time. It is a multi-year physical project.

| Peak | Height | Status |
|---|---|---|
| Mera Peak | 6,476 m | Summited, November 2026 |
| Himlung Himal | 7,126 m | Planned, October 2027 |
| Manaslu | 8,163 m | Autumn 2028 or 2029, subject to readiness |
| Everest | 8,848.86 m | Future objective, no rushed deadline |

Only the Everest expedition is crowdfunded. Mera Peak is complete, and Himlung Himal and Manaslu are self-funded and not part of this campaign. The goal is $69,000, which at $6.90 per address means at least 10,000 people. No bank, no Kickstarter, no middleman. Campaign dates will be announced here before launch.

### Mera Peak, verified

Summit photo and the Nepal Mountaineering Association certificate of ascent, with the passport number redacted. The certificate lists the height as 6,470 m and the summit sign reads 6,476 m.

<img src="docs/evidence/mera-peak-summit.jpg" alt="Summit of Mera Peak, November 2026" width="320"> <img src="docs/evidence/mera-peak-nma-certificate.jpg" alt="NMA certificate of successful ascent, Mera Peak" width="480">

<!-- Personal story goes here -->

[Follow the climb](https://twitter.com/gowdabhari)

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

## How it works

1. **Contribute.** Send USDC or USDT to `contribute()`. If your amount is more than your remaining cap or the remaining goal, it is clamped, so you are never charged more than you are allowed to give.
2. **Goal reached.** Contributions close automatically. After the deadline, the creator calls `withdraw()` to collect the funds.
3. **Goal missed.** After the deadline, each contributor calls `refund()` and gets back exactly what they put in.

## Trust model

- No admin key, no pause function and no upgrade path. The deployed code is final.
- The creator can withdraw only after the deadline, and only if the goal was reached.
- Refunds are pull-based. Each token is sent independently, so a frozen or blacklisted token cannot trap the other one. A failed transfer is recorded and can be claimed later with `claimStuck()`.
- No price oracle. Only USDC and USDT are accepted.

## Status

Pre-deployment. The contract has been through several internal review passes and is not yet deployed. The next step is a Fuji testnet deployment with a full contribute, refund and withdraw cycle. An independent third-party audit will be completed before any mainnet deployment. Until the campaign opens there is no official contract address. The address will be published here and on [@gowdabhari](https://twitter.com/gowdabhari). Do not send funds to any other address.

## Security

Eight defects (D-01 to D-08) and six pre-audit findings (F-01 to F-06) have been logged, each with its fix or status. See [docs/EVERESTORBUST_AUDIT_LOG.md](docs/EVERESTORBUST_AUDIT_LOG.md). This is a self-review and does not replace an independent audit.

## Contracts

| Contract | Purpose |
|---|---|
| `EverestOrBust.sol` | The campaign contract described above. Independent of the contracts below. |
| `CrowdFund.sol` | General-purpose all-or-nothing escrow for ETH or any ERC20 token. |
| `CrowdFundFactory.sol` | CREATE2 deployer with predictable addresses and per-creator campaign tracking. |
| `MilestoneCrowdFund.sol` | Milestone-based fund release with contributor voting. |

The last three are standalone and are not used by the Everest campaign.

## Build and test

```bash
forge install
forge build
forge test
```

Unit and fuzz tests cover EverestOrBust, including boundary, fee-on-transfer, blacklist and reentrancy cases. Every custom error has an explicit revert test.

## Documentation

- [Architecture](docs/ARCHITECTURE.md): design decisions and contract relationships
- [EverestOrBust audit log](docs/EVERESTORBUST_AUDIT_LOG.md): defects and findings
- [Security checklist](docs/AUDIT.md): general audit checklist for the repo
- [Deployment](docs/DEPLOYMENT.md): deployment parameters and steps
- [Coverage](docs/COVERAGE.md) and [Slither report](docs/SLITHER.md)
- [Changelog](CHANGELOG.md)
