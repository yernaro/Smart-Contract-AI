// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";
import "../src/AMM.sol";

contract AMMTest is Test {
    TokenA tokenA;
    TokenB tokenB;
    AMM amm;

    address user = address(1);

    function setUp() public {
        tokenA = new TokenA();
        tokenB = new TokenB();
        amm = new AMM(address(tokenA), address(tokenB));

        tokenA.mint(user, 1000 ether);
        tokenB.mint(user, 1000 ether);

        vm.startPrank(user);
        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
        vm.stopPrank();
    }

    function testAddLiquidityFirst() public {
        vm.prank(user);
        uint256 lp = amm.addLiquidity(100 ether, 100 ether);
        assertGt(lp, 0);
    }

    function testAddLiquiditySecond() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        uint256 lp = amm.addLiquidity(50 ether, 50 ether);

        assertGt(lp, 0);
    }

    function testRemoveLiquidityPartial() public {
        vm.prank(user);
        uint256 lp = amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        (uint256 a, uint256 b) = amm.removeLiquidity(lp / 2);

        assertGt(a, 0);
        assertGt(b, 0);
    }

    function testRemoveLiquidityFull() public {
        vm.prank(user);
        uint256 lp = amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        (uint256 a, uint256 b) = amm.removeLiquidity(lp);

        assertGt(a, 0);
        assertGt(b, 0);
    }

    function testSwapAtoB() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        uint256 out = amm.swap(address(tokenA), 10 ether, 0);

        assertGt(out, 0);
    }

    function testSwapBtoA() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        uint256 out = amm.swap(address(tokenB), 10 ether, 0);

        assertGt(out, 0);
    }

    function testAddLiquidityRevertZeroA() public {
    vm.prank(user);
    vm.expectRevert("Zero amount");
    amm.addLiquidity(0, 100 ether);
    }

    function testAddLiquidityRevertZeroB() public {
        vm.prank(user);
        vm.expectRevert("Zero amount");
        amm.addLiquidity(100 ether, 0);
    }

    function testRemoveLiquidityRevertZeroLP() public {
        vm.prank(user);
        vm.expectRevert("Zero LP");
        amm.removeLiquidity(0);
    }

    function testRemoveLiquidityRevertNoLiquidity() public {
        vm.prank(user);
        vm.expectRevert("No liquidity");
        amm.removeLiquidity(1 ether);
    }

    function testSwapRevertZeroInput() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        vm.expectRevert("Zero input");
        amm.swap(address(tokenA), 0, 0);
    }

    function testSwapRevertInvalidToken() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        vm.expectRevert("Invalid token");
        amm.swap(address(999), 10 ether, 0);
    }

    function testSwapRevertSlippageExceeded() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        vm.expectRevert("Slippage exceeded");
        amm.swap(address(tokenA), 10 ether, 100 ether);
    }

    function testGetAmountOutWorks() public view {
        uint256 out = amm.getAmountOut(10 ether, 100 ether, 100 ether);
        assertGt(out, 0);
    }

    function testGetAmountOutRevertZeroInput() public {
        vm.expectRevert("Zero input");
        amm.getAmountOut(0, 100 ether, 100 ether);
    }

    function testGetAmountOutRevertNoReserves() public {
        vm.expectRevert("No reserves");
        amm.getAmountOut(10 ether, 0, 100 ether);
    }

    function testReservesUpdateAfterAddLiquidity() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 200 ether);

        assertEq(amm.reserveA(), 100 ether);
        assertEq(amm.reserveB(), 200 ether);
    }

    function testReservesUpdateAfterSwap() public {
        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        uint256 reserveABefore = amm.reserveA();
        uint256 reserveBBefore = amm.reserveB();

        vm.prank(user);
        amm.swap(address(tokenA), 10 ether, 0);

        assertEq(amm.reserveA(), reserveABefore + 10 ether);
        assertLt(amm.reserveB(), reserveBBefore);
    }
}