// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MyToken} from "../src/MyToken.sol";

contract MyTokenHandler is Test {
    MyToken public token;

    address public alice = address(1);
    address public bob = address(2);
    address public charlie = address(3);

    address[] public users;

    constructor(MyToken _token) {
        token = _token;

        users.push(alice);
        users.push(bob);
        users.push(charlie);

        token.mint(alice, 1000 ether);
        token.mint(bob, 1000 ether);
        token.mint(charlie, 1000 ether);
    }

    function transfer(uint256 fromSeed, uint256 toSeed, uint256 amount) public {
        address from = users[fromSeed % users.length];
        address to = users[toSeed % users.length];

        if (from == to) return;

        uint256 balance = token.balanceOf(from);
        if (balance == 0) return;

        amount = bound(amount, 1, balance);

        vm.prank(from);
        token.transfer(to, amount);
    }
}