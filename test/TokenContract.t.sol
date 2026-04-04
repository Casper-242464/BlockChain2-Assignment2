// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "forge-std/StdInvariant.sol";
import "../src/TokenContract.sol";

contract TokenContractTest is Test {
    TokenContract public token;
    address public alice;
    address public bob;
    address public spender;
    uint256 public constant INITIAL_MINT = 1000 ether;

    function setUp() public {
        token = new TokenContract("MyToken", "MTK", 18);
        alice = vm.addr(1);
        bob = vm.addr(2);
        spender = vm.addr(3);
        token.mint(address(this), INITIAL_MINT);
    }

    function test_Deployment() public {
        assertEq(token.name(), "MyToken");
        assertEq(token.symbol(), "MTK");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), INITIAL_MINT);
        assertEq(token.balanceOf(address(this)), INITIAL_MINT);
    }

    function test_MintIncreasesSupplyAndBalance() public {
        token.mint(alice, 500 ether);

        assertEq(token.totalSupply(), INITIAL_MINT + 500 ether);
        assertEq(token.balanceOf(alice), 500 ether);
    }

    function test_RevertMintWhenNotOwner() public {
        vm.prank(alice);
        vm.expectRevert(bytes("NOT_OWNER"));
        token.mint(alice, 100 ether);
    }

    function test_TransferUpdatesBalances() public {
        token.transfer(bob, 250 ether);

        assertEq(token.balanceOf(address(this)), INITIAL_MINT - 250 ether);
        assertEq(token.balanceOf(bob), 250 ether);
    }

    function test_TransferRevertsIfInsufficientBalance() public {
        vm.expectRevert(bytes("INSUFFICIENT_BALANCE"));
        token.transfer(bob, INITIAL_MINT + 1);
    }

    function test_TransferRevertsIfToZeroAddress() public {
        vm.expectRevert(bytes("TRANSFER_TO_ZERO"));
        token.transfer(address(0), 1 ether);
    }

    function test_ApproveSetsAllowance() public {
        token.approve(spender, 200 ether);

        assertEq(token.allowance(address(this), spender), 200 ether);
    }

    function test_ApproveUpdatesAllowance() public {
        token.approve(spender, 150 ether);
        token.approve(spender, 50 ether);

        assertEq(token.allowance(address(this), spender), 50 ether);
    }

    function test_TransferFromUsesAllowance() public {
        token.mint(alice, 250 ether);
        vm.prank(alice);
        token.approve(spender, 200 ether);

        vm.prank(spender);
        token.transferFrom(alice, bob, 150 ether);

        assertEq(token.balanceOf(alice), 100 ether);
        assertEq(token.balanceOf(bob), 150 ether);
        assertEq(token.allowance(alice, spender), 50 ether);
    }

    function test_TransferFromRevertsIfAllowanceTooLow() public {
        token.mint(alice, 100 ether);
        vm.prank(alice);
        token.approve(spender, 25 ether);

        vm.prank(spender);
        vm.expectRevert(bytes("INSUFFICIENT_ALLOWANCE"));
        token.transferFrom(alice, bob, 50 ether);
    }

    function test_TransferToSelfKeepsBalance() public {
        uint256 before = token.balanceOf(address(this));
        token.transfer(address(this), 100 ether);
        assertEq(token.balanceOf(address(this)), before);
    }

    function testFuzz_Transfer(uint256 amount) public {
        vm.assume(amount <= INITIAL_MINT);

        address recipient = bob;
        token.transfer(recipient, amount);

        assertEq(token.balanceOf(address(this)), INITIAL_MINT - amount);
        assertEq(token.balanceOf(recipient), amount);
    }
}

contract TokenContractInvariantTest is Test {
    TokenContract public token;
    address public alice;
    address public bob;
    uint256 public constant TOTAL_INITIAL_SUPPLY = 1500 ether;

    function setUp() public {
        token = new TokenContract("InvariantToken", "INV", 18);
        alice = vm.addr(1);
        bob = vm.addr(2);

        token.mint(address(this), 1000 ether);
        token.mint(alice, 500 ether);

        targetContract(address(token));

        bytes4[] memory excluded = new bytes4[](1);
        excluded[0] = token.mint.selector;
        excludeSelector(FuzzSelector({addr: address(token), selectors: excluded}));
    }

    function invariant_TotalSupplyNeverChangesAfterTransfers() public view {
        assertEq(token.totalSupply(), TOTAL_INITIAL_SUPPLY);
    }

    function invariant_NoAddressBalanceExceedsTotalSupply() public view {
        assertLe(token.balanceOf(address(this)), token.totalSupply());
        assertLe(token.balanceOf(alice), token.totalSupply());
        assertLe(token.balanceOf(bob), token.totalSupply());
    }
}
