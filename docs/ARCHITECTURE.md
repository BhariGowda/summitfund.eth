# Architecture

This document describes `EverestOrBust.sol`, the campaign contract. The contract source is the final authority, and the function names below match it.

## Overview

```mermaid
flowchart LR
    C["Contributors"] -->|"contribute"| E["EverestOrBust contract"]
    E -->|"refund if goal missed"| C
    E -->|"withdraw if goal met"| CR["Creator"]
    E ---|"holds"| T["USDC and USDT"]
```

- One contract per campaign. Nothing is upgradeable and there is no admin role.
- Only USDC and USDT are accepted. There is no price oracle, because both are treated as one dollar.
- The creator, the token addresses, the start time and the deadline are set once in the constructor.
- The outcome is decided by the clock and the total raised. If the goal is met, the creator can withdraw. If it is missed, every contributor can refund.

## Campaign lifecycle

```mermaid
stateDiagram-v2
    [*] --> NotStarted
    NotStarted --> Active: start time reached
    Active --> Succeeded: deadline passes with goal met
    Active --> Failed: deadline passes with goal missed
    Succeeded --> [*]: creator withdraws
    Failed --> [*]: contributors refund
```

`getCampaignStatus()` returns the state as a number, so a frontend does not need to repeat the logic.

| Code | State | Condition |
|---|---|---|
| 0 | Not started | Before the start time |
| 1 | Active | From the start time to the deadline, inclusive |
| 2 | Succeeded | After the deadline, total raised is at least the goal |
| 3 | Failed | After the deadline, total raised is below the goal |

If the goal is reached early, contributions close immediately and `contribute()` reverts with `GoalReached`. The status stays 1 until the deadline passes. The creator cannot withdraw before the deadline.

| Function | Caller | Allowed when |
|---|---|---|
| `contribute(token, amount)` | Anyone | Active, caller below the cap, goal not yet reached |
| `withdraw()` | Creator only | After the deadline, goal met, not already withdrawn |
| `refund()` | Any contributor | After the deadline, goal missed, caller has a recorded contribution |
| `claimStuck(to, token)` | Anyone | `to` has a stuck balance in that token |

## Contribution flow

```mermaid
sequenceDiagram
    participant U as Contributor
    participant E as EverestOrBust
    participant T as USDC or USDT
    U->>T: approve the contract
    U->>E: contribute(token, amount)
    E->>E: check window, cap, goal and minimum
    E->>E: clamp to the smaller of allowance and remaining goal
    E->>T: transferFrom contributor
    E->>E: require balance increase equals amount
    E->>E: update accounting
    E-->>U: Contributed event
```

The checks run in this order:

1. The campaign has started and the deadline has not passed.
2. The amount is not zero.
3. The caller is not already at the $6.90 cap.
4. The goal has not been reached.
5. The token is USDC or USDT, and the requested amount is at least $1. The minimum applies to the requested amount before clamping, so a final top-up can be smaller.
6. The amount is clamped to the smaller of the caller's remaining allowance and the remaining goal. This keeps the total at or below $69,000 exactly.
7. The tokens are pulled, and the contract's balance must rise by exactly the amount, otherwise the call reverts with `TokenTransferFailed`.
8. State is updated and `Contributed` is emitted.

## After the deadline

```mermaid
sequenceDiagram
    participant U as Contributor
    participant CR as Creator
    participant E as EverestOrBust
    alt goal met
        CR->>E: withdraw()
        E->>CR: send the full USDC and USDT balances
    else goal missed
        U->>E: refund()
        E->>U: send back the tracked USDC and USDT
    end
```

Both outcomes are pull-based. The contract never loops over contributors.

## Accounting

USDC and USDT both use 6 decimals on Avalanche. Amounts are scaled by `1e12` to 18 decimals internally, so the cap and goal use one unit.

| Storage | Meaning |
|---|---|
| `totalRaisedNormalized` | Total across both tokens in 18 decimals. Never exceeds the goal. |
| `contributedNormalized[address]` | Per-address total in 18 decimals. Used for the cap. |
| `contributedUSDC[address]`, `contributedUSDT[address]` | Raw token amounts. Used for refunds, so contributors get back the tokens they sent. |
| `contributorCount` | Unique addresses that ever contributed. Not reduced on refund, because it records participation. |
| `stuckBalance[to][token]` | Transfers that failed and can be claimed later. |
| `withdrawn` | Set once, so `withdraw()` runs only once. |

Tokens sent straight to the contract, outside `contribute()`, are not credited to anyone. A successful `withdraw()` sweeps them to the creator along with the rest. After a failed campaign they cannot be recovered, because `refund()` pays only the tracked amounts.

## Failure isolation

USDC and USDT issuers can freeze an address. `withdraw()` and `refund()` each move two tokens, so a freeze on one token must not trap the other.

- Both functions send each token with `_trySendToken`. If a transfer fails, the amount is recorded in `stuckBalance` and `TransferStuck` is emitted, and the other token still goes through.
- `claimStuck(to, token)` retries one stuck balance. Anyone can call it, but the funds always go to `to`, never to the caller.
- `claimStuck` uses the reverting `_sendToken`, because it moves a single token per call.

## Trust boundaries

| Actor | Can | Cannot |
|---|---|---|
| Creator | Withdraw once, after the deadline, if the goal was met | Withdraw early, withdraw from a failed campaign, change any rule, pause or upgrade |
| Contributor | Contribute up to $6.90 in total, refund after a failed campaign | Refund early, exceed the cap, take another address's funds |
| Anyone | Call `claimStuck` for any address, read all views | Redirect funds to themselves |
| USDC and USDT issuers | Freeze an address (outside this contract's control) | Change balances inside the campaign accounting |

External assumptions are that USDC and USDT behave as standard 6-decimal tokens on Avalanche, and that the creator address is controlled by the creator. The audit log lists the open verification items.

## Design patterns

- **Checks-effects-interactions.** `withdraw()` and `refund()` update state before any transfer. `contribute()` is the exception: it must pull tokens before updating state so it can measure the balance change. The reentrancy guard covers it.
- **Inline reentrancy guard.** No external dependencies.
- **Pull-based refunds.** Contributors call `refund()` themselves. There are no loops and no push failures.
- **Custom errors.** Gas-efficient reverts with clear names.
- **Normalized accounting.** One 18-decimal unit for the cap and goal.
- **Balance-diff check.** `contribute()` reverts unless the received amount equals the requested amount, so token accounting and normalized accounting cannot drift apart.
- **Isolated token transfers.** One frozen token cannot trap the other, as described above.

## Other contracts in this repo

These are separate portfolio contracts. None of them is used by EverestOrBust.

- **CrowdFund.sol**: single campaign escrow for ETH or ERC20. Chain-agnostic.
- **CrowdFundFactory.sol**: CREATE2 deployer with predictable addresses and per-creator campaign tracking.
- **MilestoneCrowdFund.sol**: milestone-based release with contribution-weighted voting and pro-rata refunds when a milestone is rejected.

## Network

Avalanche C-Chain, on Fuji testnet first and then mainnet. The choice favors fast finality, low fees and full EVM compatibility, so Solidity, MetaMask and Foundry work unchanged. The other three contracts are not tied to this decision.
