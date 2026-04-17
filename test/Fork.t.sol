// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function decimals() external view returns (uint8);
    function symbol() external view returns (string memory);
}

interface IUniswapV2Router02 {
    function swapExactTokensForTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external returns (uint256[] memory amounts);

    function getAmountsOut(
        uint256 amountIn,
        address[] calldata path
    ) external view returns (uint256[] memory amounts);
}

contract ForkTest is Test {
    address constant USDC       = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant WETH       = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant UNI_ROUTER = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;

    IERC20             usdc;
    IERC20             weth;
    IUniswapV2Router02 router;

    function setUp() public {
        usdc   = IERC20(USDC);
        weth   = IERC20(WETH);
        router = IUniswapV2Router02(UNI_ROUTER);
    }

    function test_USDC_TotalSupply() public view {
        uint256 supply = usdc.totalSupply();
        assertGt(supply, 0, "USDC total supply should be > 0");

        uint256 supplyInUSDC = supply / 1e6;
        console.log("USDC total supply (whole units):", supplyInUSDC);
        console.log("USDC decimals:", usdc.decimals());
        console.log("USDC symbol:", usdc.symbol());

        assertGt(supplyInUSDC, 1_000_000_000, "Supply should be > 1 billion USDC");
    }

    function test_UniswapV2_Swap_WETH_to_USDC() public {
        uint256 amountIn = 1 ether;

        address[] memory path = new address[](2);
        path[0] = WETH;
        path[1] = USDC;

        uint256[] memory expectedAmounts = router.getAmountsOut(amountIn, path);
        uint256 expectedOut = expectedAmounts[1];
        console.log("Expected USDC out for 1 WETH:", expectedOut / 1e6, "USDC");

        deal(WETH, address(this), amountIn);
        assertEq(weth.balanceOf(address(this)), amountIn, "deal() failed");

        weth.approve(UNI_ROUTER, amountIn);

        uint256 amountOutMin = (expectedOut * 99) / 100;
        uint256[] memory amounts = router.swapExactTokensForTokens(
            amountIn,
            amountOutMin,
            path,
            address(this),
            block.timestamp + 300
        );

        uint256 usdcReceived = amounts[amounts.length - 1];
        console.log("USDC actually received:", usdcReceived / 1e6, "USDC");

        assertGt(usdcReceived, 0, "Should have received USDC");
        assertGe(usdcReceived, amountOutMin, "Slippage check failed");
        assertEq(weth.balanceOf(address(this)), 0, "All WETH should be spent");
    }

    function test_RollFork_BlockChange() public {
        uint256 supplyBefore = usdc.totalSupply();
        uint256 blockBefore  = block.number;
        console.log("Block before rollFork:", blockBefore);
        console.log("USDC supply before   :", supplyBefore / 1e6);

        vm.rollFork(blockBefore + 1000);

        uint256 supplyAfter = usdc.totalSupply();
        console.log("Block after rollFork :", block.number);
        console.log("USDC supply after    :", supplyAfter / 1e6);

        assertEq(block.number, blockBefore + 1000, "Block number should have advanced");
    }
}