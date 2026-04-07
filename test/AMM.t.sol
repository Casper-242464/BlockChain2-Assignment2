// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import "../src/AMM.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";

contract AMMTest is Test {
    AMM amm;
    TokenA tokenA;
    TokenB tokenB;
    address user = makeAddr("user");
    address user2 = makeAddr("user2");

    function setUp() public {
        tokenA = new TokenA();
        tokenB = new TokenB();
        amm = new AMM(address(tokenA), address(tokenB));

        tokenA.transfer(user, 10000 * 10**18);
        tokenB.transfer(user, 10000 * 10**18);
        tokenA.transfer(user2, 10000 * 10**18);
        tokenB.transfer(user2, 10000 * 10**18);
    }

    function testAddLiquidityFirstTime() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);
        vm.stopPrank();

        assertEq(amm.reserve0(), 1000 * 10**18);
        assertEq(amm.reserve1(), 1000 * 10**18);
        assertEq(amm.lpToken().balanceOf(user), 1000 * 10**18); // sqrt(1000*1000)
    }

    function testAddLiquiditySubsequent() public {
        // First add
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);
        vm.stopPrank();

        // Second add
        vm.startPrank(user2);
        tokenA.approve(address(amm), 500 * 10**18);
        tokenB.approve(address(amm), 500 * 10**18);
        amm.addLiquidity(500 * 10**18, 500 * 10**18);
        vm.stopPrank();

        assertEq(amm.reserve0(), 1500 * 10**18);
        assertEq(amm.reserve1(), 1500 * 10**18);
        assertEq(amm.lpToken().balanceOf(user2), 500 * 10**18);
    }

    function testRemoveLiquidityPartial() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);
        amm.removeLiquidity(500 * 10**18);
        vm.stopPrank();

        assertEq(amm.reserve0(), 500 * 10**18);
        assertEq(amm.reserve1(), 500 * 10**18);
        assertEq(amm.lpToken().balanceOf(user), 500 * 10**18);
    }

    function testRemoveLiquidityFull() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);
        amm.removeLiquidity(1000 * 10**18);
        vm.stopPrank();

        assertEq(amm.reserve0(), 0);
        assertEq(amm.reserve1(), 0);
        assertEq(amm.lpToken().balanceOf(user), 0);
    }

    function testSwapTokenAToB() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);

        uint256 amountIn = 100 * 10**18;
        uint256 expectedOut = amm.getAmountOut(amountIn, 1000 * 10**18, 1000 * 10**18);
        tokenA.approve(address(amm), amountIn);
        amm.swap(address(tokenA), amountIn, expectedOut);
        vm.stopPrank();

        assertEq(amm.reserve0(), 1100 * 10**18);
        assertEq(amm.reserve1(), 1000 * 10**18 - expectedOut);
    }

    function testSwapTokenBToA() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);

        uint256 amountIn = 100 * 10**18;
        uint256 expectedOut = amm.getAmountOut(amountIn, 1000 * 10**18, 1000 * 10**18);
        tokenB.approve(address(amm), amountIn);
        amm.swap(address(tokenB), amountIn, expectedOut);
        vm.stopPrank();

        assertEq(amm.reserve1(), 1100 * 10**18);
        assertEq(amm.reserve0(), 1000 * 10**18 - expectedOut);
    }

    function testKConstantAfterSwap() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);
        uint256 kBefore = amm.reserve0() * amm.reserve1();

        tokenA.approve(address(amm), 100 * 10**18);
        amm.swap(address(tokenA), 100 * 10**18, 0);
        uint256 kAfter = amm.reserve0() * amm.reserve1();
        vm.stopPrank();

        assertGe(kAfter, kBefore); // Due to fees
    }

    function testSlippageProtection() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);

        vm.expectRevert("Slippage protection");
        amm.swap(address(tokenA), 100 * 10**18, 1000 * 10**18); // Too high min
        vm.stopPrank();
    }

    function testZeroAmountAddLiquidity() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        vm.expectRevert("Amounts must be positive");
        amm.addLiquidity(0, 1000 * 10**18);
        vm.stopPrank();
    }

    function testZeroAmountSwap() public {
        vm.startPrank(user);
        vm.expectRevert("Amount in must be positive");
        amm.swap(address(tokenA), 0, 0);
        vm.stopPrank();
    }

    function testInvalidTokenSwap() public {
        vm.startPrank(user);
        vm.expectRevert("Invalid token");
        amm.swap(address(0), 100 * 10**18, 0);
        vm.stopPrank();
    }

    function testLargeSwap() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);

        tokenA.approve(address(amm), 500 * 10**18);
        amm.swap(address(tokenA), 500 * 10**18, 0); // Large swap
        vm.stopPrank();

        // Should succeed but with high slippage
        assertLt(amm.reserve1(), 1000 * 10**18);
    }

    function testFuzzSwap(uint256 amountIn) public {
        vm.assume(amountIn > 0 && amountIn < 100 * 10**18);
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);

        uint256 expectedOut = amm.getAmountOut(amountIn, amm.reserve0(), amm.reserve1());
        tokenA.approve(address(amm), amountIn);
        amm.swap(address(tokenA), amountIn, expectedOut);
        vm.stopPrank();
    }

    function testEvents() public {
        vm.startPrank(user);
        tokenA.approve(address(amm), 1000 * 10**18);
        tokenB.approve(address(amm), 1000 * 10**18);

        vm.expectEmit(true, false, false, true);
        emit AMM.LiquidityAdded(user, 1000 * 10**18, 1000 * 10**18, 1000 * 10**18);
        amm.addLiquidity(1000 * 10**18, 1000 * 10**18);

        uint256 amountIn = 100 * 10**18;
        uint256 amountOut = amm.getAmountOut(amountIn, 1000 * 10**18, 1000 * 10**18);
        tokenA.approve(address(amm), amountIn);
        vm.expectEmit(true, false, false, true);
        emit AMM.Swap(user, address(tokenA), amountIn, address(tokenB), amountOut);
        amm.swap(address(tokenA), amountIn, 0);

        uint256 reserve0After = 1100 * 10**18;
        uint256 reserve1After = 1000 * 10**18 - amountOut;
        uint256 amount0Remove = 500 * 10**18 * reserve0After / (1000 * 10**18);
        uint256 amount1Remove = 500 * 10**18 * reserve1After / (1000 * 10**18);
        vm.expectEmit(true, false, false, true);
        emit AMM.LiquidityRemoved(user, amount0Remove, amount1Remove, 500 * 10**18);
        amm.removeLiquidity(500 * 10**18);
        vm.stopPrank();
    }
}