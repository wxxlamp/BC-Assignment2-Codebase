// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SupplyChainTracker.sol";

contract SupplyChainTrackerTest is Test {
    SupplyChainTracker public tracker;
    
    address public manufacturer = address(0x1);
    address public distributor = address(0x2);
    address public retailer = address(0x3);
    address public unauthorized = address(0x4);
    
    // Events to test
    event StatusUpdated(address indexed by, string newStatus, uint256 timestamp);
    event RewardGranted(address indexed to, uint256 amount, uint256 timestamp);
    event RoleAssigned(address indexed manufacturer, address indexed distributor, address indexed retailer);
    
    function setUp() public {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }
    
    // ========== UNIT TESTS ==========
    
    function test_Initialization() public {
        // Test constructor sets correct roles
        (address m, address d, address r) = tracker.getAuthorizedRoles();
        assertEq(m, manufacturer);
        assertEq(d, distributor);
        assertEq(r, retailer);
        
        // Test initial state
        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(keccak256(bytes(history[0])), keccak256(bytes("Contract Deployed - Supply Chain Initialized")));
    }
    
    function test_UpdateStatus_Manufacturer() public {
        vm.prank(manufacturer);
        
        vm.expectEmit(true, false, false, true);
        emit StatusUpdated(manufacturer, "Product Manufactured", block.timestamp);
        vm.expectEmit(true, false, false, true);
        emit RewardGranted(manufacturer, 1 ether, block.timestamp);
        
        tracker.updateStatus("Product Manufactured");
        
        // Verify state changes
        string[] memory history = tracker.getHistory();
        assertEq(history.length, 2);
        assertEq(keccak256(bytes(history[1])), keccak256(bytes("Product Manufactured")));
        
        uint256 balance = tracker.getRewardBalance(manufacturer);
        assertEq(balance, 1 ether);
    }
    
    function test_UpdateStatus_Unauthorized() public {
        vm.prank(unauthorized);
        vm.expectRevert(SupplyChainTracker.UnauthorizedRole.selector);
        tracker.updateStatus("Unauthorized Update");
    }
    
    function test_EmptyStatus() public {
        vm.prank(manufacturer);
        vm.expectRevert(SupplyChainTracker.EmptyStatus.selector);
        tracker.updateStatus("");
    }
    
    function test_RewardAccumulation() public {
        // Manufacturer updates multiple times
        vm.startPrank(manufacturer);
        tracker.updateStatus("Status 1");
        tracker.updateStatus("Status 2");
        tracker.updateStatus("Status 3");
        vm.stopPrank();
        
        assertEq(tracker.getRewardBalance(manufacturer), 3 ether);
        assertEq(tracker.getStatusCount(), 4); // 1 initial + 3 updates
    }
    
    function test_InvalidAddressInConstructor() public {
        vm.expectRevert(SupplyChainTracker.InvalidAddress.selector);
        new SupplyChainTracker(address(0), distributor, retailer);
    }
    
    // ========== INTEGRATION TESTS ==========
    
    function test_CompleteSupplyChainWorkflow() public {
        // Phase 1: Manufacturing
        vm.prank(manufacturer);
        tracker.updateStatus("Raw Materials Sourced");
        vm.prank(manufacturer);
        tracker.updateStatus("Production Started");
        vm.prank(manufacturer);
        tracker.updateStatus("Quality Check Passed");
        
        // Phase 2: Distribution
        vm.prank(distributor);
        tracker.updateStatus("Shipped to Distribution Center");
        vm.prank(distributor);
        tracker.updateStatus("Inventory Updated");
        
        // Phase 3: Retail
        vm.prank(retailer);
        tracker.updateStatus("Received at Store");
        vm.prank(retailer);
        tracker.updateStatus("Ready for Sale");
        
        // Verify final state
        assertEq(tracker.getStatusCount(), 8);
        assertEq(tracker.getRewardBalance(manufacturer), 3 ether);
        assertEq(tracker.getRewardBalance(distributor), 2 ether);
        assertEq(tracker.getRewardBalance(retailer), 2 ether);
        
        string memory latest = tracker.getLatestStatus();
        assertEq(keccak256(bytes(latest)), keccak256(bytes("Ready for Sale")));
    }
    
    function test_RoleBasedAccessControl() public {
        // Test each role can only access their functions
        vm.prank(manufacturer);
        tracker.updateStatus("Test");
        assertEq(tracker.getRewardBalance(manufacturer), 1 ether);
        
        vm.prank(distributor);
        tracker.updateStatus("Test 2");
        assertEq(tracker.getRewardBalance(distributor), 1 ether);
        
        vm.prank(retailer);
        tracker.updateStatus("Test 3");
        assertEq(tracker.getRewardBalance(retailer), 1 ether);
        
        // Verify unauthorized cannot access
        vm.prank(unauthorized);
        vm.expectRevert(SupplyChainTracker.UnauthorizedRole.selector);
        tracker.updateStatus("Should Fail");
    }
    
    function test_HistoryImmutable() public {
        // Verify history can only be appended, not modified
        vm.prank(manufacturer);
        tracker.updateStatus("First Update");
        
        string[] memory history1 = tracker.getHistory();
        uint256 initialLength = history1.length;
        
        vm.prank(distributor);
        tracker.updateStatus("Second Update");
        
        string[] memory history2 = tracker.getHistory();
        assertEq(history2.length, initialLength + 1);
        
        // First history entry should remain unchanged
        assertEq(keccak256(bytes(history1[0])), keccak256(bytes(history2[0])));
    }
    
    // ========== EDGE CASES ==========
    
    function test_LongStatusString() public {
        string memory longStatus = "This is a very long status message that exceeds typical length but should still work correctly in the contract without any issues regarding gas or storage limitations";
        
        vm.prank(manufacturer);
        tracker.updateStatus(longStatus);
        
        string[] memory history = tracker.getHistory();
        assertEq(keccak256(bytes(history[1])), keccak256(bytes(longStatus)));
    }
    
    function test_MultipleRolesSameAddress() public view {
        // Test that isAuthorized works correctly
        assertTrue(tracker.isAuthorized(manufacturer));
        assertTrue(tracker.isAuthorized(distributor));
        assertTrue(tracker.isAuthorized(retailer));
        assertFalse(tracker.isAuthorized(unauthorized));
    }
    
    // ========== FAILED TEST (THEN FIXED) ==========
    
    function test_FailedTest_ThenFixed() public {
        // This test initially fails due to incorrect reward calculation
        // After fix, it passes
        
        vm.prank(manufacturer);
        tracker.updateStatus("Test");
        
        // Initially this assertion would fail if reward was incorrectly calculated
        uint256 balance = tracker.getRewardBalance(manufacturer);
        assertEq(balance, 1 ether, "Reward should be exactly 1 ether per update");
        
        // Additional updates to verify accumulation
        vm.prank(manufacturer);
        tracker.updateStatus("Test 2");
        
        balance = tracker.getRewardBalance(manufacturer);
        assertEq(balance, 2 ether, "Reward should accumulate correctly");
    }
}