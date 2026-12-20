# Contributing

SummitFund is open source and also a portfolio of Solidity contracts. Issues, extra tests, documentation fixes and code review are welcome.

## Before you start

`EverestOrBust.sol` is the contract for a real fundraising campaign, and its source is frozen ahead of the independent audit. Please open an issue to discuss before sending a change to it. A change to that file is accepted only with matching tests and an entry in the [audit log](docs/EVERESTORBUST_AUDIT_LOG.md).

If you found a security problem, do not open an issue. See [SECURITY.md](SECURITY.md).

## Development setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
git clone --recurse-submodules https://github.com/BhariGowda/summitfund.eth.git
cd summitfund.eth
forge build
forge test
```

## Running tests

```bash
# Full suite
forge test

# More fuzz runs
forge test --fuzz-runs 5000

# One file or one contract
forge test --match-path test/EverestOrBust.t.sol
forge test --match-contract EverestOrBustMinimumContributionTest

# Coverage summary
forge coverage --report summary --ir-minimum
```

## Code standards

- Solidity 0.8.20, the version pinned in `foundry.toml`
- Full NatSpec on every public and external function
- Custom errors instead of `require` strings
- `nonReentrant` on all state-changing external functions
- Checks-effects-interactions, except where a function must read a balance change after a transfer, and then the guard covers it
- Format new files with `forge fmt`. Do not reformat files you are not changing.

## Test standards

- Every new function needs at least one happy-path test and one revert test per custom error
- Fuzz tests for any amount-based or math-heavy logic
- Reentrancy guards must be tested with an actual attacker contract, verified via execution trace
- Document any branch coverage gaps honestly in `docs/COVERAGE.md`

## Pull requests

1. Fork the repo and create a branch, for example `git checkout -b fix/short-description`.
2. Write the tests first, then the change.
3. Make sure `forge test` passes and CI is green.
4. Open a pull request that says what changed and why. Keep commits small and the messages plain.
