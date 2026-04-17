// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";
import "../src/LendingPool.sol";

contract LendingPoolTest is Test {
    TokenA collateral;
    TokenB debt;
    LendingPool pool;

    address user = address(1);
    address liquidator = address(2);

    function setUp() public {
        collateral = new TokenA();
        debt = new TokenB();

        pool = new LendingPool(address(collateral), address(debt));

        collateral.mint(user, 1000 ether);
        debt.mint(address(pool), 1000 ether);
        debt.mint(liquidator, 1000 ether);

        vm.startPrank(user);
        collateral.approve(address(pool), type(uint256).max);
        debt.approve(address(pool), type(uint256).max);
        vm.stopPrank();

        vm.startPrank(liquidator);
        debt.approve(address(pool), type(uint256).max);
        vm.stopPrank();
    }

    function testDeposit() public {
        vm.prank(user);
        pool.deposit(100 ether);

        assertEq(pool.deposited(user), 100 ether);
    }

    function testBorrow() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);
        vm.stopPrank();

        assertGt(pool.borrowed(user), 0);
    }

    function testBorrowRevertOverLTV() public {
        vm.startPrank(user);
        pool.deposit(100 ether);

        vm.expectRevert("ltv exceeded");
        pool.borrow(80 ether);
        vm.stopPrank();
    }

    function testRepayPartial() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);
        pool.repay(20 ether);
        vm.stopPrank();

        assertLt(pool.borrowed(user), 50 ether);
    }

    function testRepayFull() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);
        pool.repay(100 ether);
        vm.stopPrank();

        assertEq(pool.borrowed(user), 0);
    }

    function testWithdraw() public {
        vm.prank(user);
        pool.deposit(100 ether);

        vm.prank(user);
        pool.withdraw(50 ether);

        assertEq(pool.deposited(user), 50 ether);
    }

    function testWithdrawRevertUnsafe() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(70 ether);

        vm.expectRevert("unsafe");
        pool.withdraw(50 ether);
        vm.stopPrank();
    }

    function testInterestAccrual() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);

        vm.warp(block.timestamp + 365 days);

        uint256 debtAfter = pool.debtWithInterest(user);
        vm.stopPrank();

        assertGt(debtAfter, 50 ether);
    }

    function testLiquidation() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(75 ether);
        vm.stopPrank();

        vm.warp(block.timestamp + 4 * 365 days);

        vm.prank(liquidator);
        pool.liquidate(user);

        assertEq(pool.deposited(user), 0);
        assertEq(pool.borrowed(user), 0);
    }

    function testHealthFactor() public {
        vm.startPrank(user);
        pool.deposit(100 ether);
        pool.borrow(50 ether);
        vm.stopPrank();

        assertGt(pool.healthFactor(user), 100);
    }
}