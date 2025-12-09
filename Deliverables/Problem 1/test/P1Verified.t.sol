// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import "../src/P1Verified.sol";

contract DecentralizedSupplyChainTrackerTest is Test {
    DecentralizedSupplyChainTracker tracker;

    address manufacturer = address(0x1111);
    address distributor   = address(0x2222);
    address retailer      = address(0x3333);
    address stranger      = address(0x9999);

    event UpdateStatus(address indexed contributor, string status);

    function setUp() public {
        tracker = new DecentralizedSupplyChainTracker(
            manufacturer,
            distributor,
            retailer
        );
    }

    function test_ConstructorSetsRolesCorrectly() public view {
        assertEq(tracker.MANUFACTURER(), manufacturer);
        assertEq(tracker.DISTRIBUTOR(),   distributor);
        assertEq(tracker.RETAILER(),      retailer);
    }

    function test_RevertWhen_ConstructorHasDuplicateAddresses() public {
        vm.expectRevert(DecentralizedSupplyChainTracker.DuplicateAddress.selector);
        new DecentralizedSupplyChainTracker(manufacturer, manufacturer, retailer);
    }

    function test_ManufacturerCanUpdateStatus() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Manufactured");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Manufactured");

        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(manufacturer), 1);
    }

    function test_DistributorCanUpdateStatus() public {
        vm.prank(distributor);
        tracker.updateStatus("Shipped");

        vm.prank(distributor);
        assertEq(tracker.getRewardBalance(distributor), 1);
    }

    function test_RetailerCanUpdateStatus() public {
        vm.prank(retailer);
        tracker.updateStatus("Sold");

        vm.prank(retailer);
        assertEq(tracker.getRewardBalance(retailer), 1);
    }

    function test_RevertWhen_StrangerUpdatesStatus() public {
        vm.prank(stranger);
        vm.expectRevert(DecentralizedSupplyChainTracker.InvalidCaller.selector);
        tracker.updateStatus("Hacked");
    }

    function test_UpdateStatusEmitsEvent() public {
        vm.expectEmit(true, false, false, true);
        emit UpdateStatus(manufacturer, "Manufactured");

        vm.prank(manufacturer);
        tracker.updateStatus("Manufactured");
    }

    function test_MultipleUpdatesAccumulateCorrectly() public {
        vm.prank(manufacturer); tracker.updateStatus("M1");
        vm.prank(distributor);  tracker.updateStatus("D1");
        vm.prank(manufacturer); tracker.updateStatus("M2");
        vm.prank(retailer);     tracker.updateStatus("R1");

        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(manufacturer), 2);

        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(distributor), 1);

        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(retailer), 1);

        string[] memory h = tracker.getHistory();
        assertEq(h.length, 4);
        assertEq(h[0], "M1");
        assertEq(h[1], "D1");
        assertEq(h[2], "M2");
        assertEq(h[3], "R1");
    }

    function test_getHistoryIsPublicReadable() public view {
        tracker.getHistory();
    }

    function test_RevertWhen_StrangerCallsGetRewardBalance() public {
        vm.prank(stranger);
        vm.expectRevert(DecentralizedSupplyChainTracker.Unauthorized.selector);
        tracker.getRewardBalance(manufacturer);
    }

    function test_ParticipantCanQueryAnyBalance() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Init");

        vm.prank(retailer);
        uint256 bal = tracker.getRewardBalance(manufacturer);
        assertEq(bal, 1);
    }

    function test_InitialBalancesAreZero() public {
        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(manufacturer), 0);

        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(distributor), 0);

        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(retailer), 0);

        vm.prank(manufacturer);
        assertEq(tracker.getRewardBalance(stranger), 0);
    }
}