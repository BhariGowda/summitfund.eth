// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {EverestOrBust} from "../../src/EverestOrBust.sol";
import {MockERC20} from "../mocks/MockERC20.sol";

/// @dev Drives random contributions, refunds and a deadline jump against the campaign.
contract EverestOrBustHandler is Test {
    EverestOrBust public campaign;
    MockERC20 public usdc;
    MockERC20 public usdt;
    address[] public actors;
    bool public ended;
    uint256 public accepted;
    uint256 public refunded;
    mapping(address => bool) public hasContributed;
    uint256 public distinctContributors;

    constructor(EverestOrBust _campaign, MockERC20 _usdc, MockERC20 _usdt) {
        campaign = _campaign;
        usdc = _usdc;
        usdt = _usdt;
        for (uint256 i = 0; i < 20; i++) {
            actors.push(address(uint160(0xA11CE0 + i)));
        }
    }

    function actorCount() external view returns (uint256) {
        return actors.length;
    }

    function contribute(uint256 actorSeed, bool useUsdt, uint256 amount) external {
        address actor = actors[actorSeed % actors.length];
        MockERC20 token = useUsdt ? usdt : usdc;
        amount = bound(amount, 1e6, 10e6); // $1 to $10, so the $6.9 cap clamp is exercised
        token.mint(actor, amount);
        vm.startPrank(actor);
        token.approve(address(campaign), amount);
        try campaign.contribute(address(token), amount) {
            accepted++;
            if (!hasContributed[actor]) {
                hasContributed[actor] = true;
                distinctContributors++;
            }
        } catch {}
        vm.stopPrank();
    }

    function refund(uint256 actorSeed) external {
        address actor = actors[actorSeed % actors.length];
        vm.prank(actor);
        try campaign.refund() {
            refunded++;
        } catch {}
    }

    function endCampaign() external {
        // Let enough contributions land first, so refunds have something to act on.
        if (ended || accepted < 15) return;
        ended = true;
        vm.warp(campaign.deadline() + 1);
    }
}

contract EverestOrBustInvariantTest is StdInvariant, Test {
    uint256 constant START = 1765324800;

    EverestOrBust campaign;
    MockERC20 usdc;
    MockERC20 usdt;
    EverestOrBustHandler handler;

    function setUp() public {
        usdc = new MockERC20();
        usdt = new MockERC20();
        usdc.setDecimals(6);
        usdt.setDecimals(6);
        campaign = new EverestOrBust(address(0xC0FFEE), address(usdc), address(usdt), START);
        vm.warp(START);
        handler = new EverestOrBustHandler(campaign, usdc, usdt);
        targetContract(address(handler));
    }

    /// Total raised can never pass the goal.
    function invariant_TotalRaisedNeverExceedsGoal() public view {
        assertLe(campaign.totalRaisedNormalized(), campaign.GOAL());
    }

    /// The running total always equals the sum of every contributor's balance.
    function invariant_TotalRaisedEqualsSumOfContributions() public view {
        uint256 sum;
        for (uint256 i = 0; i < handler.actorCount(); i++) {
            sum += campaign.contributedNormalized(handler.actors(i));
        }
        assertEq(campaign.totalRaisedNormalized(), sum);
    }

    /// No address ever holds more than the per-address cap.
    function invariant_NoContributorExceedsCap() public view {
        for (uint256 i = 0; i < handler.actorCount(); i++) {
            assertLe(campaign.contributedNormalized(handler.actors(i)), campaign.CAP_PER_ADDRESS());
        }
    }

    /// Normalized accounting always matches the per-token accounting.
    function invariant_NormalizedMatchesTokenAmounts() public view {
        for (uint256 i = 0; i < handler.actorCount(); i++) {
            address a = handler.actors(i);
            uint256 tokens = campaign.contributedUSDC(a) + campaign.contributedUSDT(a);
            assertEq(campaign.contributedNormalized(a), tokens * 1e12);
        }
    }

    /// The contract holds exactly what it owes: no more, no less.
    function invariant_BalancesMatchTrackedContributions() public view {
        uint256 usdcSum;
        uint256 usdtSum;
        for (uint256 i = 0; i < handler.actorCount(); i++) {
            usdcSum += campaign.contributedUSDC(handler.actors(i));
            usdtSum += campaign.contributedUSDT(handler.actors(i));
        }
        assertEq(usdc.balanceOf(address(campaign)), usdcSum);
        assertEq(usdt.balanceOf(address(campaign)), usdtSum);
    }

    /// contributorCount is never decremented, so it equals the distinct actors who contributed.
    function invariant_ContributorCountMatchesDistinctContributors() public view {
        assertEq(campaign.contributorCount(), handler.distinctContributors());
    }

    function afterInvariant() public {
        emit log_named_uint("accepted contributions", handler.accepted());
        emit log_named_uint("successful refunds", handler.refunded());
        emit log_named_uint("distinct contributors", handler.distinctContributors());
        emit log_named_uint("total raised (normalized)", campaign.totalRaisedNormalized());
    }
}
