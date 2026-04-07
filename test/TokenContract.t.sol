// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "forge-std/StdInvariant.sol";
import "../src/TokenContract.sol";

contract TokenContractTest is Test {
    TokenContract public contract;
    address public owner = address(1);
    address public user1 = address(2);
    address public user2 = address(3);

    function setUp() public {
        contract = new TokenContract("TestToken", "TT");
        contract.transferOwnership(owner);
    }
}

contract TokenContractInvariantTest is Test {

}
