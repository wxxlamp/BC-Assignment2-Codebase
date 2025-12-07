// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/problem1.sol";

contract SupplyChainTrackerTest is Test {
    SupplyChainTracker tracker;

    address manufacturer = address(0x1);
    address distributor  = address(0x2);
    address retailer     = address(0x3);
    address attacker     = address(0x4);

    function setUp() public {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    function testConstructorStoresRoles() public view{
        assertEq(tracker.manufacturers(), manufacturer);
        assertEq(tracker.distributors(), distributor);
        assertEq(tracker.retailers(), retailer);
    }

    function testUpdateStatusByManufacturer() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Packaged");

        uint256 reward = tracker.getRewardBalance(manufacturer);
        assertEq(reward, tracker.REWARD_AMOUNT());
    }

    function testUpdateStatusByDistributor() public {
        vm.prank(distributor);
        tracker.updateStatus("Dispatched");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Dispatched");

        uint256 reward = tracker.getRewardBalance(distributor);
        assertEq(reward, tracker.REWARD_AMOUNT());
    }

    function testUpdateStatusByRetailer() public {
        vm.prank(retailer);
        tracker.updateStatus("Delivered");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Delivered");

        uint256 reward = tracker.getRewardBalance(retailer);
        assertEq(reward, tracker.REWARD_AMOUNT());
    }

    function testUpdateStatusRevertsForUnauthorized() public {
        vm.prank(attacker);
        vm.expectRevert(bytes("Unauthorized access"));
        tracker.updateStatus("Hacked");
    }

    function testUpdateStatusRejectsEmptyString() public {
        vm.prank(manufacturer);
        vm.expectRevert(bytes("Status cannot be empty"));
        tracker.updateStatus("");
    }

    function testMultipleStatusUpdatesAndHistory() public {
        vm.startPrank(manufacturer);
        tracker.updateStatus("Packaged");
        vm.stopPrank();

        vm.prank(distributor);
        tracker.updateStatus("Dispatched");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 2);
        assertEq(history[0], "Packaged");
        assertEq(history[1], "Dispatched");
    }

    function testRewardAccumulatesPerUpdate() public {
        vm.startPrank(manufacturer);
        tracker.updateStatus("Packaged");
        tracker.updateStatus("Ready_For_Dispatch");
        vm.stopPrank();

        uint256 reward = tracker.getRewardBalance(manufacturer);
        // 2 updated，reward is 2 * REWARD_AMOUNT
        assertEq(reward, 2 * tracker.REWARD_AMOUNT());
    }

    function testGetRewardBalanceForNonParticipantIsZero() public view{
        uint256 reward = tracker.getRewardBalance(attacker);
        assertEq(reward, 0);
    }

    // ============ Integration ============
    function testIntegration_FullSupplyChainFlowAndRewards() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");

        vm.prank(distributor);
        tracker.updateStatus("Dispatched");

        vm.prank(retailer);
        tracker.updateStatus("Delivered");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 3);
        assertEq(history[0], "Packaged");
        assertEq(history[1], "Dispatched");
        assertEq(history[2], "Delivered");

        assertEq(
            tracker.getRewardBalance(manufacturer),
            tracker.REWARD_AMOUNT()
        );
        assertEq(
            tracker.getRewardBalance(distributor),
            tracker.REWARD_AMOUNT()
        );
        assertEq(
            tracker.getRewardBalance(retailer),
            tracker.REWARD_AMOUNT()
        );
    }

    // ===== Example of "fail and then fix"  =====

    function testFaultExample_BadAssertion() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");
        uint256 reward = tracker.getRewardBalance(manufacturer);

        // fail, because REWARD_AMOUNT is not 0
        // assertEq(reward, 0);

        // Fix
        assertEq(reward, tracker.REWARD_AMOUNT());
    }
}
