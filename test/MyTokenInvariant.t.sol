// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {StdInvariant} from "forge-std/StdInvariant.sol";
import {Test} from "forge-std/Test.sol";
import {MyToken} from "../src/MyToken.sol";
import {MyTokenHandler} from "./MyTokenHandler.t.sol";

contract MyTokenInvariantTest is StdInvariant, Test {
    MyToken token;
    MyTokenHandler handler;

    address alice = address(1);
    address bob = address(2);
    address charlie = address(3);

    uint256 initialSupply;

    function setUp() public {
        token = new MyToken();
        handler = new MyTokenHandler(token);

        targetContract(address(handler));

        initialSupply = token.totalSupply();
    }

    function invariant_totalSupplyNeverChanges() public view {
        assertEq(token.totalSupply(), initialSupply);
    }

    function invariant_noUserHasMoreThanTotalSupply() public view {
        assertLe(token.balanceOf(alice), token.totalSupply());
        assertLe(token.balanceOf(bob), token.totalSupply());
        assertLe(token.balanceOf(charlie), token.totalSupply());
    }
}