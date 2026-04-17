// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MyToken} from "../src/MyToken.sol";

contract MyTokenTest is Test {
    MyToken token;

    address alice = address(1);
    address bob = address(2);

    function setUp() public {
        token = new MyToken();
    }

    function testMint() public {
        token.mint(alice, 1000);
        assertEq(token.balanceOf(alice), 1000);
    }

    function testTransfer() public {
        token.mint(alice, 1000);

        vm.prank(alice);
        token.transfer(bob, 300);

        assertEq(token.balanceOf(bob), 300);
    }

    function testApprove() public {
        vm.prank(alice);
        token.approve(bob, 500);

        assertEq(token.allowance(alice, bob), 500);
    }

    function testTransferFullBalance() public {
        token.mint(alice, 500);

        vm.prank(alice);
        token.transfer(bob, 500);

        assertEq(token.balanceOf(alice), 0);
        assertEq(token.balanceOf(bob), 500);
    }

    function testTransferRevertIfNotEnoughBalance() public {
        token.mint(alice, 100);

        vm.prank(alice);
        vm.expectRevert();
        token.transfer(bob, 200);
    }

    function testTransferFrom() public {
        token.mint(alice, 1000);

        vm.prank(alice);
        token.approve(bob, 300);

        vm.prank(bob);
        token.transferFrom(alice, bob, 300);

        assertEq(token.balanceOf(bob), 300);
    }

    function testTransferFromRevertNoAllowance() public {
        token.mint(alice, 1000);

        vm.prank(bob);
        vm.expectRevert();
        token.transferFrom(alice, bob, 100);
    }

    function testTransferFromRevertNotEnoughAllowance() public {
        token.mint(alice, 1000);

        vm.prank(alice);
        token.approve(bob, 100);

        vm.prank(bob);
        vm.expectRevert();
        token.transferFrom(alice, bob, 200);
    }

    function testAllowanceDecreaseAfterTransferFrom() public {
        token.mint(alice, 1000);

        vm.prank(alice);
        token.approve(bob, 500);

        vm.prank(bob);
        token.transferFrom(alice, bob, 200);

        assertEq(token.allowance(alice, bob), 300);
    }

    function testApproveOverwrite() public {
        vm.startPrank(alice);
        token.approve(bob, 500);
        token.approve(bob, 200);
        vm.stopPrank();

        assertEq(token.allowance(alice, bob), 200);
    }
    
    function testFuzz_Transfer(address receiver, uint256 amount) public {
        vm.assume(receiver != address(0));
        vm.assume(receiver != alice);

        amount = bound(amount, 1, 1e18);

        token.mint(alice, amount);

        vm.prank(alice);
        token.transfer(receiver, amount);

        assertEq(token.balanceOf(alice), 0);
        assertEq(token.balanceOf(receiver), amount);
        assertEq(token.totalSupply(), amount);
    }
}