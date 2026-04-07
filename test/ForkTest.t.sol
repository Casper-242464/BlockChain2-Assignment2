// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
}

interface IUniswapV2Router {
    function swapExactETHForTokens(
        uint amountOutMin, 
        address[] calldata path, 
        address to, 
        uint deadline
    ) external payable returns (uint[] memory amounts);
}

contract ForkTest is Test {
    // Canonical Mainnet Addresses
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant UNISWAP_V2_ROUTER = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;

    function setUp() public {
        vm.createSelectFork("https://eth.drpc.org");
    }

    function testReadUSDCTotalSupply() public view {
        uint256 supply = IERC20(USDC).totalSupply();
        console.log("Real USDC Total Supply:", supply / 1e6);
        assertGt(supply, 0);
    }

    function testSimulateUniswapSwap() public {
        address[] memory path = new address[](2);
        path[0] = WETH;
        path[1] = USDC;

        vm.deal(address(this), 10 ether);

        IUniswapV2Router(UNISWAP_V2_ROUTER).swapExactETHForTokens{value: 1 ether}(
            0,
            path,
            address(this),
            block.timestamp + 15
        );

        uint256 usdcBalance = IERC20(USDC).balanceOf(address(this));
        console.log("USDC received from swap:", usdcBalance / 1e6);
        assertGt(usdcBalance, 0);
    }

    function testRollFork() public {
        uint256 startBlock = block.number;
        vm.rollFork(startBlock - 5);
        assertEq(block.number, startBlock - 5);
        console.log("Successfully rolled back to block:", block.number);
    }
}