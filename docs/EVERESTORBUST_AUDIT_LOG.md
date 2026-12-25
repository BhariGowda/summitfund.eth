# EverestOrBust Self-Audit Log

Every defect found in `EverestOrBust.sol` during internal review, how it was fixed, and where the regression test lives. This is a self-review. It is not a substitute for an independent third-party audit, which is planned before any mainnet deployment.

## Defects (D series)

| ID | Severity | Issue | Fix |
|---|---|---|---|
| D-01 | High | `refund()` never decremented `totalRaisedNormalized`, so refunded money still counted toward the goal | Decrement on refund |
| D-02 | High | `redeemExcess()` allowed double redemption | Function removed entirely, since the goal cap makes overfunding impossible |
| D-03 | Medium | `contribute()` violated checks-effects-interactions | State updates ordered around the external call, guarded by `nonReentrant` |
| D-04 | Low | Constructor accepted zero addresses | Zero-address validation added |
| D-05 | High | One blacklisted token could trap an entire refund or withdrawal | `_trySendToken` plus `stuckBalance` and `claimStuck()` isolate each token |
| D-06 | High | `contribute()` capped only against the per-address cap, so total raised could pass the goal | Cap against `min(remainingAllowance, remainingGoal)` |
| D-07 | Medium | Fee-on-transfer handling could desync token accounting from normalized accounting | Revert on any received-versus-requested mismatch, since only USDC and USDT are accepted |
| D-08 | Low | Constructor never validated `_start` against the current time | `InvalidStartTime` error added |

D-06 to D-08 were found in an independent pre-audit review after several internal passes, which is why an external audit remains required.

## Pre-audit review findings (F series)

| ID | Severity | Finding | Status |
|---|---|---|---|
| F-01 | Medium | `contributorCount` could be inflated with dust contributions | Fixed: `MIN_CONTRIBUTION` of $1, checked on the requested amount before any clamp |
| F-02 | Low | Constructor accepted the same address for USDC and USDT | Fixed: reverts with `UnsupportedToken` |
| F-03 | Info | Avalanche USDT return-value behavior should be verified on-chain | Open: verify on Fuji and mainnet before deployment |
| F-04 | Info | Tokens sent directly to the contract have no sender record and are not refundable | Documented in NatSpec as known behavior |
| F-05 | Cosmetic | `claimStuck()` reused the `NothingToRefund` error | Fixed: dedicated `NothingToClaim` error |
| F-06 | Info | `claimStuck()` is callable by anyone, but funds always go to `to` | Documented in NatSpec as intentional |
| F-07 | Low | Malformed token return data (short, or not a 32-byte word) made `abi.decode` revert inside `_trySendToken`, so one misbehaving token could revert a refund or withdrawal and block the other token's payout | Fixed: `_transferSucceeded` treats anything other than empty data or a word equal to 1 as a failed transfer. 7 regression tests in `test/EverestOrBustReturnData.t.sol`, including a fuzz test over return modes |

## External review dispositions (EVB series)

A third-party style review of the contract raised four items. Each was checked against the source and a reproduction was written where the claim was testable.

| ID | Claim | Disposition |
|---|---|---|
| EVB-01 | A refund reverts when a token returns malformed data | Confirmed with a failing test first, then fixed. Tracked as F-07 |
| EVB-02 | A token could return true without transferring, or transfer and then return false | Trust assumption, not a confirmed vulnerability. No contract change. Contributions are protected by the balance-difference check. Payouts rely on the token being honest. Residual risk: USDC and USDT are issuer-controlled and could change behavior. No exploit was demonstrated. Real return behavior on Avalanche is checked under F-03. Both behaviors are pinned in `test/EverestOrBustDishonestToken.t.sol`: a token that moves funds and returns false makes `claimStuck()` pay the same refund twice if the token later behaves normally, and a token that returns true without moving funds leaves them in the contract |
| EVB-03 | Tokens sent directly to the contract are stranded after a failed campaign | Declined as deliberate design. Same as F-04: direct transfers have no sender record, are not credited, and go to the creator on success |
| EVB-04 | Deployment could point at the wrong chain or the wrong token addresses | Planned as deployment script controls, not a constructor change: chain ID check, bytecode present at both token addresses, decimals equal to 6, and a match against the canonical addresses. Open until the script exists |

## Static analysis (Slither 0.11.5)

Scope is `EverestOrBust.sol`. The other contracts in `src/` come from an earlier project and are not part of this campaign. Every finding was read against the code.

| Detector | Where | Disposition |
|---|---|---|
| reentrancy-balance | `contribute`, balance read around the pull | Safe by design. The balance difference is compared only after the pull returns, and any mismatch reverts (D-07). `contribute` is `nonReentrant`, and `test_RevertWhen_ReentrantContribute` covers an attempt |
| reentrancy-no-eth, reentrancy-benign | `contribute` | Accounting is written after the pull because the credited amount is only known once the balance difference is checked. The function is `nonReentrant`, and the other readers of this state are views or guarded functions. The two accepted tokens are plain ERC-20 tokens without transfer hooks, to be confirmed on the deployed implementations under F-03 |
| reentrancy-no-eth, reentrancy-benign | `refund`, `withdraw`, `_trySendToken` | Owed amounts, totals and `withdrawn` are cleared before any token call. The only write after a call is the `stuckBalance` record of a failed transfer. All four state-changing functions are `nonReentrant` |
| incorrect-equality | `_transferSucceeded` | False positive. It compares return data length and value, not a balance or an ether amount |
| timestamp | constructor, `contribute`, `withdraw`, `refund`, views | Expected. Deadlines need block time. A validator can move it by seconds, which shifts a cutoff by seconds in a 69-day campaign |
| low-level-calls | token helpers | Intentional, for return-data handling (F-07) |
| naming-convention | `USDC`, `USDT` | Immutable token addresses in uppercase, kept as is |
| cyclomatic-complexity | `contribute` (12) | Informational. Covered by unit, fuzz and invariant tests |
| solc-version | pragma `^0.8.20` | Three compiler bugs are listed. The contract has no inline assembly, `foundry.toml` sets no custom optimizer sequence, and `.selector` is only taken from `IERC20.transfer` and `IERC20.transferFrom`. Pragma and compiler left unchanged, as tested |

## Deliberate design decisions

- No pause function and no admin override. Donors do not have to trust an admin key.
- No upgradability. The deployed code is the code contributors can read.
- Token decimals are fixed at 6 rather than read from the token, which removes an external call.
- Any received-versus-requested balance mismatch reverts. Only USDC and USDT are accepted.

## Test coverage

`test/EverestOrBust.t.sol` covers unit, boundary, fee-on-transfer, blacklist resilience, reentrancy, constructor validation, goal-cap interaction, and minimum-contribution cases, including a fuzz test.

`test/EverestOrBustReturnData.t.sol` covers token return-data modes (normal, empty, short, garbage word, false, reverting) on the refund path, including a fuzz test that refunds never revert and the other token is still paid.

`test/invariants/EverestOrBustInvariants.t.sol` runs stateful invariant tests (20 actors, 256 runs of 100 calls) over contributions, per-address caps, normalized versus per-token accounting, refunds, held balances matching tracked contributions, and the contributor count. The goal cannot be reached with 20 actors at the per-address cap, so these invariants cover the failed-campaign path only. The withdraw path is covered by the unit tests. Two deliberate breaks were checked against these invariants and both were caught: skipping the `totalRaisedNormalized` decrement on refund (D-01), and not clearing `contributedUSDC` on refund (double refund).
