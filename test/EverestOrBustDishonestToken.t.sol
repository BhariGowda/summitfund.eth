// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EverestOrBust} from "../src/EverestOrBust.sol";

/// @dev Token that misreports transfer results. It exists only to pin the documented
///      trust assumption (audit log EVB-02). It is not a model of real USDC or USDT.
contract DishonestToken {
    enum Mode {
        Honest,
        FalseAfterMove,
        TrueNoMove
    }

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    Mode public mode;

    function setMode(Mode m) external {
        mode = m;
    }

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        if (mode == Mode.TrueNoMove) return true;
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return mode == Mode.Honest;
    }
}

/// @dev Pins what happens when a token misreports a transfer. These describe behavior under
///      a dishonest token. They are not vulnerabilities in canonical USDC or USDT.
contract EverestOrBustDishonestTokenTest is Test {
    EverestOrBust internal campaign;
    DishonestToken internal usdc;
    DishonestToken internal usdt;

    address internal creator = makeAddr("creator");
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");
    uint256 internal start;

    function setUp() public {
        usdc = new DishonestToken();
        usdt = new DishonestToken();
        start = block.timestamp + 1 days;
        campaign = new EverestOrBust(creator, address(usdc), address(usdt), start);

        address[2] memory users = [alice, bob];
        for (uint256 i = 0; i < 2; i++) {
            usdc.mint(users[i], 10e6);
            vm.prank(users[i]);
            usdc.approve(address(campaign), type(uint256).max);
        }

        vm.warp(start);
        vm.prank(alice);
        campaign.contribute(address(usdc), 3e6);
        vm.prank(bob);
        campaign.contribute(address(usdc), 3e6);

        // Goal is missed, so both can refund.
        vm.warp(start + 70 days);
    }

    /// Token moves the funds but reports false: the refund is recorded as stuck although it
    /// was paid. If the token later behaves normally, claimStuck pays the same amount again,
    /// and the second payment comes out of the other contributor's share.
    function test_trustAssumption_movesThenReturnsFalse_recoveredTokenPaysTwice() public {
        usdc.setMode(DishonestToken.Mode.FalseAfterMove);
        vm.prank(alice);
        campaign.refund();
        assertEq(usdc.balanceOf(alice), 10e6, "alice was paid");
        assertEq(campaign.stuckBalance(alice, address(usdc)), 3e6, "recorded as stuck anyway");

        usdc.setMode(DishonestToken.Mode.Honest);
        campaign.claimStuck(alice, address(usdc));
        assertEq(usdc.balanceOf(alice), 13e6, "alice paid twice");
        assertEq(usdc.balanceOf(address(campaign)), 0, "pool drained");

        vm.prank(bob);
        campaign.refund();
        assertEq(usdc.balanceOf(bob), 7e6, "bob received nothing");
        assertEq(campaign.stuckBalance(bob, address(usdc)), 3e6, "bob's refund is stuck");

        // Conservation: nothing was created or lost, alice's gain is bob's loss.
        assertEq(usdc.balanceOf(alice) + usdc.balanceOf(bob), 20e6);
    }

    /// Token reports true without moving anything: the refund counts as paid, the
    /// contributor's record is cleared, and the funds stay in the contract for good.
    function test_trustAssumption_returnsTrueWithoutMoving_fundsStayInContract() public {
        usdc.setMode(DishonestToken.Mode.TrueNoMove);
        vm.prank(alice);
        campaign.refund();
        assertEq(usdc.balanceOf(alice), 7e6, "alice received nothing");
        assertEq(campaign.stuckBalance(alice, address(usdc)), 0, "nothing recorded as stuck");

        vm.expectRevert();
        vm.prank(alice);
        campaign.refund();

        usdc.setMode(DishonestToken.Mode.Honest);
        vm.prank(bob);
        campaign.refund();
        assertEq(usdc.balanceOf(bob), 10e6, "bob refunded normally");
        assertEq(usdc.balanceOf(address(campaign)), 3e6, "alice's share is stranded");
    }
}
