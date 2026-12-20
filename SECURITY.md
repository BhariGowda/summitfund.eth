# Security Policy

## Status

EverestOrBust is not deployed and no contract holds funds yet. It has been self-reviewed, see the [audit log](docs/EVERESTORBUST_AUDIT_LOG.md), and has not had an independent audit. An independent audit is planned before any mainnet deployment.

## Supported versions

| Component | Supported |
|---|---|
| `EverestOrBust.sol` on `main` | Yes |
| Other contracts in this repo | Best effort. They are standalone and not used by the campaign. |

## Reporting a vulnerability

Please report privately. Do not open a public issue or pull request for a security problem.

1. Use GitHub private vulnerability reporting. Open the [Security tab](https://github.com/BhariGowda/summitfund.eth/security/advisories/new) and choose "Report a vulnerability".
2. If you cannot use GitHub, send a direct message to [@gowdabhari](https://twitter.com/gowdabhari) on X asking for a private channel. Do not put details in the first message.

Please include the affected file and function, steps to reproduce (a Foundry test is ideal) and the impact you expect.

## What to expect

I aim to acknowledge a report within 7 days and give a first assessment within 14 days. Fixes for valid reports are made in private, and the reporter is credited in the audit log with their permission. Please allow a reasonable time to fix the issue before disclosing it publicly.

There is no bug bounty at this time.

## Scope

In scope: `src/EverestOrBust.sol` and the deployment scripts in `script/`.

Out of scope: bugs in USDC, USDT or Avalanche itself, the unbuilt frontend scaffold, social engineering and phishing, findings already listed in the audit log, and reports with no realistic impact.

## Safe harbor

I will not take action against good-faith research that follows this policy, avoids harming other users and does not touch funds that are not yours.

## Scams

The official contract address will be published only in the [README](README.md) and on [@gowdabhari](https://twitter.com/gowdabhari). I will never ask you to send funds or share keys in a direct message.
