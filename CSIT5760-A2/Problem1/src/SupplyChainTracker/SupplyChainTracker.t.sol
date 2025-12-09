// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "@forge-std/Test.sol";
import {SupplyChainTracker} from "./SupplyChainTracker.sol";

contract SupplyChainTrackerTest is Test {
    SupplyChainTracker public tracker;

    address public manufacturer = address(0x1);
    address public distributor = address(0x2);
    address public retailer = address(0x3);
    address public unauthorized = address(0x4);

    event StatusUpdated(address indexed updater, string status, uint256 timestamp, uint256 rewardAwarded);

    function setUp() public {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    // ==================== Constructor Tests ====================

    function test_Constructor_SetsRolesCorrectly() public view {
        assertEq(tracker.MANUFACTURER(), manufacturer, "Manufacturer not set correctly");
        assertEq(tracker.DISTRIBUTOR(), distributor, "Distributor not set correctly");
        assertEq(tracker.RETAILER(), retailer, "Retailer not set correctly");
    }

    function test_Constructor_RevertWithZeroAddressManufacturer() public {
        vm.expectRevert("Invalid manufacturer address");
        new SupplyChainTracker(address(0), distributor, retailer);
    }

    function test_Constructor_RevertWithZeroAddressDistributor() public {
        vm.expectRevert("Invalid distributor address");
        new SupplyChainTracker(manufacturer, address(0), retailer);
    }

    function test_Constructor_RevertWithZeroAddressRetailer() public {
        vm.expectRevert("Invalid retailer address");
        new SupplyChainTracker(manufacturer, distributor, address(0));
    }

    // ==================== updateStatus Tests ====================

    function test_UpdateStatus_ManufacturerCanUpdate() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1, "History length should be 1");
        assertEq(history[0], "Packaged", "Status should be 'Packaged'");
    }

    function test_UpdateStatus_DistributorCanUpdate() public {
        vm.prank(distributor);
        tracker.updateStatus("In Transit");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1, "History length should be 1");
        assertEq(history[0], "In Transit", "Status should be 'In Transit'");
    }

    function test_UpdateStatus_RetailerCanUpdate() public {
        vm.prank(retailer);
        tracker.updateStatus("Delivered");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1, "History length should be 1");
        assertEq(history[0], "Delivered", "Status should be 'Delivered'");
    }

    function test_UpdateStatus_UnauthorizedCannotUpdate() public {
        vm.prank(unauthorized);
        vm.expectRevert(SupplyChainTracker.UnauthorizedCaller.selector);
        tracker.updateStatus("Unauthorized Update");
    }

    function test_UpdateStatus_RevertWithEmptyString() public {
        vm.prank(manufacturer);
        vm.expectRevert(SupplyChainTracker.EmptyStatus.selector);
        tracker.updateStatus("");
    }

    function test_UpdateStatus_MultipleUpdatesAppendCorrectly() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");

        vm.prank(distributor);
        tracker.updateStatus("Dispatched");

        vm.prank(retailer);
        tracker.updateStatus("Delivered");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 3, "History should have 3 entries");
        assertEq(history[0], "Packaged", "First status incorrect");
        assertEq(history[1], "Dispatched", "Second status incorrect");
        assertEq(history[2], "Delivered", "Third status incorrect");
    }

    function test_UpdateStatus_EmitsEventCorrectly() public {
        vm.prank(manufacturer);

        vm.expectEmit(true, false, false, true);
        emit StatusUpdated(manufacturer, "Packaged", block.timestamp, 10);

        tracker.updateStatus("Packaged");
    }

    // ==================== Reward Mechanism Tests ====================

    function test_RewardBalance_InitiallyZero() public view {
        assertEq(tracker.getRewardBalance(manufacturer), 0, "Initial balance should be 0");
        assertEq(tracker.getRewardBalance(distributor), 0, "Initial balance should be 0");
        assertEq(tracker.getRewardBalance(retailer), 0, "Initial balance should be 0");
    }

    function test_RewardBalance_IncreasesAfterUpdate() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");

        assertEq(tracker.getRewardBalance(manufacturer), 10, "Reward should be 10");
    }

    function test_RewardBalance_AccumulatesOverMultipleUpdates() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Raw Material Received");

        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");

        vm.prank(manufacturer);
        tracker.updateStatus("Quality Checked");

        assertEq(tracker.getRewardBalance(manufacturer), 30, "Total reward should be 30");
    }

    function test_RewardBalance_IndependentForEachParticipant() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Packaged");

        vm.prank(distributor);
        tracker.updateStatus("Dispatched");

        vm.prank(distributor);
        tracker.updateStatus("In Transit");

        assertEq(tracker.getRewardBalance(manufacturer), 10, "Manufacturer reward should be 10");
        assertEq(tracker.getRewardBalance(distributor), 20, "Distributor reward should be 20");
        assertEq(tracker.getRewardBalance(retailer), 0, "Retailer reward should be 0");
    }

    function test_RewardBalance_UnauthorizedHasNoReward() public view {
        assertEq(tracker.getRewardBalance(unauthorized), 0, "Unauthorized should have 0 reward");
    }

    // ==================== History Tracking Tests ====================

    function test_GetHistory_InitiallyEmpty() public view {
        string[] memory history = tracker.getHistory();
        assertEq(history.length, 0, "Initial history should be empty");
    }

    function test_GetHistory_ReturnsCorrectOrder() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Status 1");

        vm.prank(distributor);
        tracker.updateStatus("Status 2");

        vm.prank(retailer);
        tracker.updateStatus("Status 3");

        string[] memory history = tracker.getHistory();
        assertEq(history[0], "Status 1", "Order incorrect");
        assertEq(history[1], "Status 2", "Order incorrect");
        assertEq(history[2], "Status 3", "Order incorrect");
    }

    function test_GetHistory_ImmutableAfterRetrieval() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Original Status");

        string[] memory history1 = tracker.getHistory();

        vm.prank(distributor);
        tracker.updateStatus("New Status");

        // Original memory array should not be affected
        assertEq(history1.length, 1, "Original array should still have 1 element");

        string[] memory history2 = tracker.getHistory();
        assertEq(history2.length, 2, "New array should have 2 elements");
    }

    function test_GetHistoryLength_ReturnsCorrectValue() public {
        assertEq(tracker.getHistoryLength(), 0, "Initial length should be 0");

        vm.prank(manufacturer);
        tracker.updateStatus("Status 1");
        assertEq(tracker.getHistoryLength(), 1, "Length should be 1");

        vm.prank(distributor);
        tracker.updateStatus("Status 2");
        assertEq(tracker.getHistoryLength(), 2, "Length should be 2");
    }

    // ==================== Authorization Tests ====================

    function test_IsAuthorized_ReturnsTrueForManufacturer() public view {
        assertTrue(tracker.isAuthorized(manufacturer), "Manufacturer should be authorized");
    }

    function test_IsAuthorized_ReturnsTrueForDistributor() public view {
        assertTrue(tracker.isAuthorized(distributor), "Distributor should be authorized");
    }

    function test_IsAuthorized_ReturnsTrueForRetailer() public view {
        assertTrue(tracker.isAuthorized(retailer), "Retailer should be authorized");
    }

    function test_IsAuthorized_ReturnsFalseForUnauthorized() public view {
        assertFalse(tracker.isAuthorized(unauthorized), "Unauthorized should not be authorized");
    }

    // ==================== Integration Tests ====================

    function test_Integration_CompleteSupplyChainJourney() public {
        // Manufacturer packages the product
        vm.prank(manufacturer);
        tracker.updateStatus("Raw materials sourced");

        vm.prank(manufacturer);
        tracker.updateStatus("Product manufactured");

        vm.prank(manufacturer);
        tracker.updateStatus("Quality inspection passed");

        vm.prank(manufacturer);
        tracker.updateStatus("Packaged and ready for shipment");

        // Distributor handles logistics
        vm.prank(distributor);
        tracker.updateStatus("Picked up from manufacturer");

        vm.prank(distributor);
        tracker.updateStatus("In transit to distribution center");

        vm.prank(distributor);
        tracker.updateStatus("Arrived at distribution center");

        vm.prank(distributor);
        tracker.updateStatus("Dispatched to retailer");

        // Retailer receives and delivers
        vm.prank(retailer);
        tracker.updateStatus("Received at retail location");

        vm.prank(retailer);
        tracker.updateStatus("Delivered to customer");

        // Verify history
        string[] memory history = tracker.getHistory();
        assertEq(history.length, 10, "Should have 10 status updates");

        // Verify rewards
        assertEq(tracker.getRewardBalance(manufacturer), 40, "Manufacturer should have 40 tokens");
        assertEq(tracker.getRewardBalance(distributor), 40, "Distributor should have 40 tokens");
        assertEq(tracker.getRewardBalance(retailer), 20, "Retailer should have 20 tokens");

        // Verify last status
        assertEq(history[9], "Delivered to customer", "Final status should be delivery");
    }

    function test_Integration_SameRoleMultipleUpdates() public {
        // Same role can make multiple updates
        for (uint256 i = 0; i < 5; i++) {
            vm.prank(manufacturer);
            tracker.updateStatus(string(abi.encodePacked("Update ", vm.toString(i + 1))));
        }

        assertEq(tracker.getHistoryLength(), 5, "Should have 5 updates");
        assertEq(tracker.getRewardBalance(manufacturer), 50, "Should have 50 tokens");
    }

    // ==================== Edge Cases and Fuzzing ====================

    function testFuzz_UpdateStatus_WithVariousStrings(string memory status) public {
        vm.assume(bytes(status).length > 0 && bytes(status).length < 1000);

        vm.prank(manufacturer);
        tracker.updateStatus(status);

        string[] memory history = tracker.getHistory();
        assertEq(history[0], status, "Status should match input");
        assertEq(tracker.getRewardBalance(manufacturer), 10, "Should receive reward");
    }

    function testFuzz_UpdateStatus_MultipleCallers(uint8 callerIndex, string memory status) public {
        vm.assume(bytes(status).length > 0 && bytes(status).length < 1000);

        address caller;
        if (callerIndex % 3 == 0) {
            caller = manufacturer;
        } else if (callerIndex % 3 == 1) {
            caller = distributor;
        } else {
            caller = retailer;
        }

        vm.prank(caller);
        tracker.updateStatus(status);

        assertEq(tracker.getRewardBalance(caller), 10, "Caller should receive reward");
    }

    function test_EdgeCase_VeryLongStatus() public {
        string memory longStatus =
            "This is a very long status update that contains a lot of information about the product journey and various details that might be relevant for tracking purposes in a complex supply chain system with multiple stakeholders and requirements";

        vm.prank(manufacturer);
        tracker.updateStatus(longStatus);

        string[] memory history = tracker.getHistory();
        assertEq(history[0], longStatus, "Long status should be stored correctly");
    }

    function test_EdgeCase_SpecialCharactersInStatus() public {
        string memory specialStatus = "Status: @#$%^&*()_+-=[]{}|;:',.<>?/`~";

        vm.prank(manufacturer);
        tracker.updateStatus(specialStatus);

        string[] memory history = tracker.getHistory();
        assertEq(history[0], specialStatus, "Special characters should be stored correctly");
    }

    function test_EdgeCase_UnicodeCharactersInStatus() public {
        string memory unicodeStatus = unicode"Product 产品 🚚 Delivered ✓";

        vm.prank(manufacturer);
        tracker.updateStatus(unicodeStatus);

        string[] memory history = tracker.getHistory();
        assertEq(history[0], unicodeStatus, "Unicode should be stored correctly");
    }

    // ==================== Gas Optimization Tests ====================

    function test_Gas_SingleUpdate() public {
        vm.prank(manufacturer);
        uint256 gasBefore = gasleft();
        tracker.updateStatus("Packaged");
        uint256 gasUsed = gasBefore - gasleft();

        console.log("Gas used for single update:", gasUsed);
        assertTrue(gasUsed < 150000, "Gas usage should be reasonable");
    }

    function test_Gas_MultipleUpdates() public {
        uint256 totalGas = 0;

        for (uint256 i = 0; i < 10; i++) {
            vm.prank(manufacturer);
            uint256 gasBefore = gasleft();
            tracker.updateStatus(string(abi.encodePacked("Update ", vm.toString(i))));
            totalGas += gasBefore - gasleft();
        }

        console.log("Average gas per update:", totalGas / 10);
    }
}
