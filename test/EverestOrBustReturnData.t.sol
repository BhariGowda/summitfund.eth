// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EverestOrBust} from "../src/EverestOrBust.sol";

/// @dev Token whose transfer() return data is chosen by the test. transferFrom always works.
///      The balance moves only in the Normal and NoData modes. In every other mode the
///      transfer did not happen, so the amount must end up recorded as stuck.
contract ReturnModeToken {
    enum Mode {
        Normal,
        NoData,
        Short,
        Garbage,
        False,
        Reverts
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

    function transfer(address to, uint256 amount) external {
        Mode m = mode;
        if (m == Mode.Reverts) revert("blocked");
        if (m == Mode.Normal || m == Mode.NoData) {
            balanceOf[msg.sender] -= amount;
            balanceOf[to] += amount;
        }
        assembly {
            switch m
            case 0 {
                mstore(0x00, 1)
                return(0x00, 0x20)
            }
            case 1 {
                return(0x00, 0x00)
            }
            case 2 {
                mstore8(0x00, 1)
                return(0x00, 0x01)
            }
            case 3 {
                mstore(0x00, 2)
                return(0x00, 0x20)
            }
            case 4 {
                mstore(0x00, 0)
                return(0x00, 0x20)
            }
        }
    }
}

contract EverestOrBustReturnDataTest is Test {
    event TransferStuck(address indexed to, address indexed token, uint256 amount);

    EverestOrBust internal campaign;
    ReturnModeToken internal usdc;
    ReturnModeToken internal usdt;

    address internal creator = makeAddr("creator");
    address internal alice = makeAddr("alice");

    function setUp() public {
        usdc = new ReturnModeToken();
        usdt = new ReturnModeToken();
        uint256 start = block.timestamp + 1 days;
        campaign = new EverestOrBust(creator, address(usdc), address(usdt), start);

        usdc.mint(alice, 10e6);
        usdt.mint(alice, 10e6);
        vm.startPrank(alice);
        usdc.approve(address(campaign), type(uint256).max);
        usdt.approve(address(campaign), type(uint256).max);
        vm.stopPrank();

        vm.warp(start);
        vm.startPrank(alice);
        campaign.contribute(address(usdc), 3e6);
        campaign.contribute(address(usdt), 3.9e6);
        vm.stopPrank();

        // The goal is far away, so the campaign has failed once the deadline passes.
        vm.warp(campaign.deadline() + 1);
    }

    function test_refund_normalTokens_paysBoth() public {
        vm.prank(alice);
        campaign.refund();
        assertEq(usdc.balanceOf(alice), 10e6);
        assertEq(usdt.balanceOf(alice), 10e6);
        assertEq(campaign.stuckBalance(alice, address(usdc)), 0);
    }

    function test_refund_noReturnData_isSuccess() public {
        usdc.setMode(ReturnModeToken.Mode.NoData);
        vm.prank(alice);
        campaign.refund();
        assertEq(usdc.balanceOf(alice), 10e6);
        assertEq(campaign.stuckBalance(alice, address(usdc)), 0);
    }

    function test_refund_shortReturnData_recordsStuck_andPaysOtherToken() public {
        usdc.setMode(ReturnModeToken.Mode.Short);

        vm.expectEmit(true, true, false, true, address(campaign));
        emit TransferStuck(alice, address(usdc), 3e6);
        vm.prank(alice);
        campaign.refund();

        assertEq(usdt.balanceOf(alice), 10e6);
        assertEq(usdc.balanceOf(alice), 7e6);
        assertEq(campaign.stuckBalance(alice, address(usdc)), 3e6);

        // Once the token behaves again the stuck amount is paid exactly once.
        usdc.setMode(ReturnModeToken.Mode.Normal);
        campaign.claimStuck(alice, address(usdc));
        assertEq(usdc.balanceOf(alice), 10e6);
        assertEq(campaign.stuckBalance(alice, address(usdc)), 0);
    }

    function test_refund_garbageReturnWord_recordsStuck() public {
        usdc.setMode(ReturnModeToken.Mode.Garbage);
        vm.prank(alice);
        campaign.refund();
        assertEq(usdt.balanceOf(alice), 10e6);
        assertEq(campaign.stuckBalance(alice, address(usdc)), 3e6);
    }

    function test_refund_falseReturn_recordsStuck() public {
        usdc.setMode(ReturnModeToken.Mode.False);
        vm.prank(alice);
        campaign.refund();
        assertEq(usdt.balanceOf(alice), 10e6);
        assertEq(campaign.stuckBalance(alice, address(usdc)), 3e6);
    }

    function test_refund_revertingToken_recordsStuck() public {
        usdc.setMode(ReturnModeToken.Mode.Reverts);
        vm.prank(alice);
        campaign.refund();
        assertEq(usdt.balanceOf(alice), 10e6);
        assertEq(campaign.stuckBalance(alice, address(usdc)), 3e6);
    }

    /// Whatever the first token returns, refund never reverts, the other token is
    /// always paid, and the first token's amount is either paid or recorded, never both.
    function testFuzz_refund_anyReturnMode_neverReverts(uint8 rawMode) public {
        usdc.setMode(ReturnModeToken.Mode(uint8(bound(rawMode, 0, 5))));
        vm.prank(alice);
        campaign.refund();
        assertEq(usdt.balanceOf(alice), 10e6);
        assertEq(usdc.balanceOf(alice) + campaign.stuckBalance(alice, address(usdc)), 10e6);
    }
}
