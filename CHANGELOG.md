# Changelog

## [2.1.1] - 2026-12-25
### Security
- Malformed token return data (short, or not a 32-byte word) is now treated as a failed transfer instead of reverting inside `_trySendToken`, so one misbehaving token can no longer block the other token's refund or withdrawal (F-07)
- 7 regression tests in `test/EverestOrBustReturnData.t.sol`, including a fuzz test over return modes
- 2 tests in `test/EverestOrBustDishonestToken.t.sol` pin the documented behavior for tokens that misreport transfer results (EVB-02)
- Dispositions for the external review items (EVB-01 to EVB-04) added to `docs/EVERESTORBUST_AUDIT_LOG.md`

## [2.1.0] - 2026-11-24
### Security
- Goal cap: `contribute()` now caps against the remaining goal as well as the per-address cap (D-06)
- Fee-on-transfer: any received-versus-requested mismatch now reverts instead of reconciling (D-07)
- Constructor rejects a start time in the past (D-08) and identical USDC and USDT addresses (F-02)
- Added a $1 minimum contribution so dust cannot inflate the contributor count (F-01)
- `claimStuck()` now reverts with a dedicated `NothingToClaim` error (F-05)
- NatSpec documents direct-transfer behavior and the permissionless `claimStuck()` (F-04, F-06)
- Full defect and finding log in `docs/EVERESTORBUST_AUDIT_LOG.md`

### Changed
- Fixed campaign dates removed from the docs; the start date is chosen at deployment
- `lcov.info` ignored, `foundry.lock` tracked

## [2.0.0] - 2026-08-XX
### Changed — Avalanche Pivot
- **Network:** Ethereum mainnet + Sepolia → Avalanche C-Chain mainnet + Fuji testnet
  - Prioritizes sub-2-second finality, low fees, full EVM compatibility (zero Solidity changes needed)
  - `foundry.toml` and `.env.example` updated: `AVALANCHE_RPC_URL`/`FUJI_RPC_URL` replace `ETH_RPC_URL`/`SEPOLIA_RPC_URL`, Snowtrace replaces Etherscan
- **Tokens:** DAI dropped, USDC + USDT only
  - Public campaign, no anonymity — centrally issued, compliance-backed stablecoins fit better than DAI's crypto-collateralized model
  - Both tokens are 6 decimals on Avalanche — `_normalize`/`_denormalize` simplified, no more mixed-decimal handling
  - `EverestOrBust.sol` constructor: `(creator, usdc, usdt, dai, start)` → `(creator, usdc, usdt, start)`
- Repo renamed to match ENS domain: `BhariGowda/SummitFund` → `BhariGowda/summitfund.eth`
- 206/206 tests passing post-pivot; EverestOrBust coverage improved to 100% lines / 97.9% statements / 91.67% branch / 100% functions
- All 5 prior self-audit fixes (D-01 through D-05) and the fee-on-transfer hardening carried over unchanged — chain-independent Solidity logic
- All documentation rewritten: README, ARCHITECTURE, DEPLOYMENT, COVERAGE, SUMMITFUND.md playbook

## [1.5.0] - 2026-07-05
### Changed
- `EverestOrBust.sol` — contribution cap reduced from $69 to $6.9 per address
  - Goal stays $69,000 — now requires 10,000 contributors instead of 1,000
  - Truly community-funded: $6.9 is accessible to anyone, anywhere
  - Campaign dates updated: Dec 10 2026 – Feb 17 2027 (69 days)
  - All 39 tests updated and passing with new parameters
- `foundry.toml` — increased gas limit for 10k-contributor test loops

## [1.4.0] - 2026-06-27
### Added
- `EverestOrBust.sol` — the actual Everest summit 2027 fundraise contract
  - Accepts USDC, USDT, and DAI (stablecoins only, no oracle needed)
  - $69 per-address contribution cap enforced on-chain
  - $69,000 goal, 69-day campaign (Jan 1 – Mar 10 2027)
  - Auto-refund if goal not met by deadline
  - Pro-rata excess redemption if campaign is overfunded
  - Inline reentrancy guard (no external dependencies)
- `script/DeployEverestOrBust.s.sol` — deploy script for Ethereum mainnet and Sepolia testnet
- 33 tests covering all revert paths including a real reentrancy attack via malicious token

## [1.3.0] - 2026-06-20
### Added
- Explicit reentrancy guard test for `CrowdFund.withdraw()` via a malicious creator contract, verified by execution trace
- `TokenTransferFailed` revert test for `MilestoneCrowdFund.contribute()`

### Fixed
- `lib/forge-std` registered as a proper git submodule (was a plain directory dump causing CI failures on a fresh clone)
- GitHub Actions CI workflow added, running the full test suite on every push and PR

### Changed
- Branch coverage: 80.23% -> 81.61% (148 tests passing)

## [1.2.0] - 2026-06-17
### Changed
- Fuzz runs increased to 1000
- Gas snapshot added
- README updated with accurate test count

## [1.1.0] - 2026-06-10
### Added
- ERC20 token support
- MilestoneCrowdFund.sol - milestone-based fund releases
- 139 tests passing
- Security audit checklist (docs/AUDIT.md)
- Deployment guide (docs/DEPLOYMENT.md)

## [1.0.0] - 2026-06-08
### Added
- CrowdFund.sol - ETH crowdfunding with escrow
- CrowdFundFactory.sol - CREATE2 deployer
- 44 tests passing
## June 2026 Update
- 146 tests passing (unit, fuzz, invariant)
- Full security tooling (Slither, GitHub Actions CI)
- Deployment pending (Sepolia testnet first, then Ethereum mainnet)
