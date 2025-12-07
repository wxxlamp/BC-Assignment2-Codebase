// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/problem1.sol";

contract SupplyChainTrackerTest is Test {
    SupplyChainTracker tracker;

    address manufacturer = address(0x111);
    address distributor  = address(0x222);
    address retailer     = address(0x333);
    address attacker     = address(0x999);

    function setUp() public {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    // ============ ✅ BASIC DEPLOYMENT TESTS ============

    function testInitialRoles() public view {
        assertEq(tracker.getManufacturerAddress(), manufacturer);
        assertEq(tracker.getDistributorAddress(), distributor);
        assertEq(tracker.getRetailerAddress(), retailer);
    }

    function testRewardPerUpdate() public view {
        uint expected = 1 * 10 ** tracker.decimals();
        assertEq(tracker.getEachFullCoin(), expected);
    }

    function testInitialHistoryIsEmpty() public view {
        string[] memory history = tracker.getHistory();
        assertEq(history.length, 0);
    }

    function testInitialBalancesAreZero() public view {
        assertEq(tracker.balanceOf(manufacturer), 0);
        assertEq(tracker.balanceOf(distributor), 0);
        assertEq(tracker.balanceOf(retailer), 0);
    }


    // ============ ❌ REVERT TESTS (SECURITY) ============

    function testUnauthorizedCannotUpdateStatus() public {
        vm.prank(attacker);
        vm.expectRevert("Unauthorized: Unauthorized user");
        tracker.updateStatus("Hacked");
    }

    function testEmptyStatusShouldFail() public {
        vm.prank(manufacturer);
        vm.expectRevert("Status cannot be empty");
        tracker.updateStatus("");
    }


    // ============ ✅ CORE BUSINESS LOGIC TESTS ============

    function testManufacturerCanUpdateStatus() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Manufactured");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Manufactured");

        uint reward = tracker.getEachFullCoin();
        assertEq(tracker.balanceOf(manufacturer), reward);
    }

    function testDistributorCanUpdateStatus() public {
        vm.prank(distributor);
        tracker.updateStatus("Shipped");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Shipped");

        uint reward = tracker.getEachFullCoin();
        assertEq(tracker.balanceOf(distributor), reward);
    }

    function testRetailerCanUpdateStatus() public {
        vm.prank(retailer);
        tracker.updateStatus("Delivered");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Delivered");

        uint reward = tracker.getEachFullCoin();
        assertEq(tracker.balanceOf(retailer), reward);
    }


    // ============ ✅ MULTIPLE UPDATES (INTEGRATION STYLE) ============

    function testFullSupplyChainFlow() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Manufactured");

        vm.prank(distributor);
        tracker.updateStatus("Shipped");

        vm.prank(retailer);
        tracker.updateStatus("Delivered");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 3);

        assertEq(history[0], "Manufactured");
        assertEq(history[1], "Shipped");
        assertEq(history[2], "Delivered");

        uint reward = tracker.getEachFullCoin();

        assertEq(tracker.balanceOf(manufacturer), reward);
        assertEq(tracker.balanceOf(distributor), reward);
        assertEq(tracker.balanceOf(retailer), reward);
    }


    // ============ ✅ VIEW FUNCTIONS TESTS ============

    function testGetRewardBalance() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Quality Checked");

        uint reward = tracker.getEachFullCoin();
        uint balance = tracker.getRewardBalance(manufacturer);

        assertEq(balance, reward);
    }

    function testGetHistoryLength() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Step 1");

        vm.prank(distributor);
        tracker.updateStatus("Step 2");

        uint256 length = tracker.getHistoryLength();

        assertEq(length, 2);
    }

}
