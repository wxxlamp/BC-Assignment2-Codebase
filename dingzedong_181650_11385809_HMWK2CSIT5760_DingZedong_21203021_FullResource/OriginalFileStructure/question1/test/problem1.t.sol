// SPDX-License-Identifier: GPL-2.0-or-later
// author: Byron Ding
pragma solidity ^0.8.0;


import { SupplyChainTracking } from "../src/problem1.sol";
import { Test } from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";


contract TestSupplyChainTracking is Test {

    SupplyChainTracking supplyChainTrackingContract;

    // Remember not use the Pre-compiled addresses
    // 0x1 - 0x9
    // 0x10 - 0xFF
    address manufacturer = address(0x111);
    address distributor = address(0x112);
    address retailer = address(0x113);
    address[] authorizedAddresses = [manufacturer, distributor, retailer];

    address unauthorized = address(0x11f);

    function setUp() public {
        supplyChainTrackingContract = new SupplyChainTracking(manufacturer, distributor, retailer);
    }

    function testAccessBasicParameters() public view {
        // Check the initial roles are set correctly
        assertEq(supplyChainTrackingContract.getManufacturerAddress(), manufacturer);
        assertEq(supplyChainTrackingContract.getDistributorAddress(), distributor);
        assertEq(supplyChainTrackingContract.getRetailerAddress(), retailer);

        // Check the EACH_FULL_COIN is set correctly
        uint256 expectedEachFullCoin = 10 ** uint256(supplyChainTrackingContract.decimals());
        assertEq(supplyChainTrackingContract.getEachFullCoin(), expectedEachFullCoin);

        // Check the coin name and symbol
        assertEq(supplyChainTrackingContract.name(), "SupplyChainCoin");
        assertEq(supplyChainTrackingContract.symbol(), "SCC");
    }

    

    // Test unauthorized user cannot update status
    function testUnauthorizedUpdate() public {
        // Tell the Virtual Machine to act as the unauthorized user
        // act as the address specified
        vm.prank(unauthorized);

        // Expect a revert with the specific error message
        vm.expectRevert("Unauthorized: Unauthorized user");   

        // Try to update status
        supplyChainTrackingContract.updateStatus("In Transit");
    

    
    }

    function testGetRewardBalance() public view {
        // Check the initial balance of the authorized users is 0
        for (uint eachRewardedUser = 0; eachRewardedUser < authorizedAddresses.length; eachRewardedUser++) {
            assertEq(supplyChainTrackingContract.balanceOf(authorizedAddresses[eachRewardedUser]), 0);
        }
    }

    function testGetHistory() public view {
        // Check the initial history is empty
        string[] memory history = supplyChainTrackingContract.getHistory();
        assertEq(history.length, 0);
    }

    function testAuthorizedUpdateAndHistory() public {
        for (uint eachAuthorizedUser = 0; eachAuthorizedUser < authorizedAddresses.length; eachAuthorizedUser++) {
            // Tell the Virtual Machine to act as the authorized user
            vm.prank(authorizedAddresses[eachAuthorizedUser]);

            // Update status
            supplyChainTrackingContract.updateStatus("In Production");

            // Check the history
            string[] memory history = supplyChainTrackingContract.getHistory();
            assertEq(history.length, eachAuthorizedUser + 1);
            assertEq(history[eachAuthorizedUser], "In Production");

            // Check the balance of the authorized user
            uint256 expectedBalance = supplyChainTrackingContract.getEachFullCoin();
            assertEq(supplyChainTrackingContract.balanceOf(authorizedAddresses[eachAuthorizedUser]), expectedBalance);

            // print the history
            // If needed,
            // remember to add "import {console} from "forge-std/console.sol";"
            // to the top of this file
            // And add " -vvvv" when running the test
            // e.g., "forge test -vvvv"
            for (uint eachHistoryIndex = 0; eachHistoryIndex < history.length; eachHistoryIndex++) {
                console.log(history[eachHistoryIndex]);
            }
        }

    }
}
