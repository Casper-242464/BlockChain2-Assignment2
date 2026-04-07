// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {TokenContract} from "../src/TokenContract.sol";

contract TokenContractTest is Test {
    TokenContract public tokenContract;
    address public owner = makeAddr("owner");
    address public user1 = makeAddr("user1");
    address public user2 = makeAddr("user2");

    function setUp() public {
        tokenContract = new TokenContract("TestToken", "TT");
        tokenContract.transferOwnership(owner);
        targetContract(address(tokenContract));

        vm.prank(owner);
        tokenContract.mint(user1, 1000e18);
    }

    function testMintInitial() public view {
        assertEq(tokenContract.balanceOf(user1), 1000e18);
    }

    function test_RevertWhenMintNonOwner() public {
        vm.prank(user1);
        vm.expectRevert();
        tokenContract.mint(user2, 100e18);
    }

    function testTransfer() public {
        vm.prank(user1);
        assertTrue(tokenContract.transfer(user2, 100e18));
        assertEq(tokenContract.balanceOf(user2), 100e18);
    }

    function testTransferZero() public {
        vm.prank(user1);
        bool success = tokenContract.transfer(user2, 0); 
        assertTrue(success);
    }

    function testTransferToSelf() public {
        vm.prank(user1);
        assertTrue(tokenContract.transfer(user1, 100e18));
        assertEq(tokenContract.balanceOf(user1), 1000e18);
    }

    function testApprove() public {
        vm.prank(user1);
        tokenContract.approve(user2, 500e18);
        assertEq(tokenContract.allowance(user1, user2), 500e18);
    }

    function testTransferFrom() public {
        vm.prank(user1);
        tokenContract.approve(address(this), 200e18);
        
        assertTrue(tokenContract.transferFrom(user1, user2, 200e18));
        assertEq(tokenContract.balanceOf(user2), 200e18);
    }

    function test_RevertWhenTransferFromInsufficientAllowance() public {
        vm.prank(user1);
        tokenContract.approve(address(this), 50e18);
        vm.expectRevert();
        tokenContract.transferFrom(user1, user2, 100e18);
    }

    function test_RevertWhenTransferFromInsufficientBalance() public {
        vm.prank(user1);
        tokenContract.approve(address(this), 2000e18);
        vm.expectRevert();
        tokenContract.transferFrom(user1, user2, 1500e18);
    }

    function testIncreaseAllowance() public {
        vm.prank(user1);
        tokenContract.approve(user2, 100e18);
        assertEq(tokenContract.allowance(user1, user2), 100e18);
    }


//                Fuzz
    function testFuzzTransfer(uint256 amount) public {
        amount = bound(amount, 0, 1000e18);
        
        vm.prank(user1);
        assertTrue(tokenContract.transfer(user2, amount));
        assertEq(tokenContract.balanceOf(user2), amount); 
    }


//              Invariant
    function invariant_TotalSupplyNeverDecreases() public view {
        assertGe(tokenContract.totalSupply(), 1000e18);
    }

    function invariant_BalanceLimit() public view {
        assertLe(tokenContract.balanceOf(user1), tokenContract.totalSupply());
        assertLe(tokenContract.balanceOf(user2), tokenContract.totalSupply());
    }
}