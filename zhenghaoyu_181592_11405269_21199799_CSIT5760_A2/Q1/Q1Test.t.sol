// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Test.sol";
import "../src/Q1.sol";

contract Q1Test is Test {
    address manufacturer = address(0xA1);
    address distributor = address(0xB2);
    address retailer = address(0xC3);

    SupplyChainTracker tracker;

    function setUp() public {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    function testManufacturerCanUpdate() public {
        vm.prank(manufacturer);
        tracker.updateByManufacturer();
        assertEq(tracker.getCurrentStatus(), "Packaged");
    }

    function testDistributorMustWaitForPackaged() public {
        vm.prank(distributor);
        vm.expectRevert(bytes("Must be packaged first"));
        tracker.updateByDistributor();
    }

    function testPartial() public {
        vm.prank(manufacturer);
        tracker.updateByManufacturer();
        vm.prank(distributor);
        tracker.updateByDistributor();

        assertEq(tracker.getCurrentStatus(), "Dispatched");
        string[] memory hist = tracker.getHistory();
        assertEq(hist.length, 2);
    }

    function testFullLifecycle() public {
        vm.prank(manufacturer);
        tracker.updateByManufacturer();
        vm.prank(distributor);
        tracker.updateByDistributor();
        vm.prank(retailer);
        tracker.updateByRetailer();

        assertEq(tracker.getCurrentStatus(), "Delivered");
        string[] memory hist = tracker.getHistory();
        assertEq(hist.length, 3);
    }

    function testRewardAccrual() public {
        vm.prank(manufacturer);
        tracker.updateByManufacturer();
        assertEq(tracker.getRewardBalance(manufacturer), 1);
    }
}