// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

import "remix_tests.sol"; 
import "./Q1_SupplyChainTracker.sol"; 

contract SupplyChainTest {
    SupplyChainTracker tracker;
    
    // Set up test addresses
    address manu = address(this); 
    address dist = address(0x123);
    address retl = address(0x456);

    // Deploy contract before all tests
    function beforeAll() public {
        tracker = new SupplyChainTracker(manu, dist, retl);
    }

    // Test 1: Check role initialization
    function checkInitialRoles() public {
        Assert.equal(tracker.manufacturer(), manu, "Manufacturer should be this contract");
        Assert.equal(tracker.distributor(), dist, "Distributor should be set correctly");
    }

    // Test 2: Test status update functionality
    function testUpdateStatus() public {
        string memory status = "Product Created";
        
        // Execute update
        tracker.updateStatus(status);
        
        // Verify total updates count
        Assert.equal(tracker.totalUpdates(), uint256(1), "Total updates should be 1");
        
        // Verify reward points (REWARD_PER_UPDATE = 1)
        uint256 balance = tracker.getRewardBalance(address(this));
        Assert.equal(balance, uint256(1), "Reward should be 1 after update");
    }
    
    // Test 3: Verify history retrieval
    function testHistory() public {
        // Retrieve the first history entry
        string memory savedStatus = tracker.getHistory()[0];
        Assert.equal(savedStatus, "Product Created", "Status text should match");
    }
}