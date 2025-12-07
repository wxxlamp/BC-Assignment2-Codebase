// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import {SupplyChainTracker} from "../contracts/SupplyChainTracker.sol";

contract SupplyChainTrackerTest is Test {
    SupplyChainTracker tracker;

    address manufacturer;
    address distributor;
    address retailer;
    address outsider;

    function setUp() public {
        manufacturer = makeAddr("manufacturer");
        distributor  = makeAddr("distributor");
        retailer     = makeAddr("retailer");
        outsider     = makeAddr("outsider");

        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    function testRoleGatedUpdatesAndRewards() public {
        // outsider cannot update
        vm.prank(outsider);
        vm.expectRevert();
        tracker.updateStatus("hack");

        // empty string revert
        vm.prank(manufacturer);
        vm.expectRevert();
        tracker.updateStatus("");

        // normal chain
        vm.prank(manufacturer);
        tracker.updateStatus("Manufactured");

        vm.prank(distributor);
        tracker.updateStatus("Dispatched");

        vm.prank(retailer);
        tracker.updateStatus("Delivered");

        // history length
        string[] memory hist = tracker.getHistory();
        assertEq(hist.length, 3);

        // reward balances
        assertEq(tracker.getRewardBalance(manufacturer), 1);
        assertEq(tracker.getRewardBalance(distributor), 1);
        assertEq(tracker.getRewardBalance(retailer), 1);
    }
}
