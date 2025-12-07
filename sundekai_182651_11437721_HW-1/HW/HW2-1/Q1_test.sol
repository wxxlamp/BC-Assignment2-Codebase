// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/Q1.sol";

contract SupplyChainTrackerTest is SupplyChainTracker {
    
    constructor() SupplyChainTracker(TestsAccounts.getAccount(0), TestsAccounts.getAccount(1), TestsAccounts.getAccount(2), TestsAccounts.getAccount(3)){}
    
    function testInitialState() public {     
        string memory state = getCurrentState();
        Assert.equal(state, "Uncreated", "Initial state should be Uncreated");
    }
    
    
    /// #sender: account(1)
    function testNotManufacturerUpdate() public {
        try this.updateStatus("Product is created") {
            Assert.ok(false, "Not Manufacturer must be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only manufacturer can update from Uncreated (creating) state", "Expected revert reason mismatch");
        }
    }

    /// #sender: account(0)
    function testManufacturerUpdate() public {
        this.updateStatus("Product is created");

        string memory state = this.getCurrentState();
        Assert.equal(state, "Created", "State should be Created after manufacturer update");

        Assert.equal(this.getRewardBalance(msg.sender), 1 ether, "Manufacturer should be rewarded");
    }
    
    /// #sender: account(0)
    function testNotDistributorUpdate() public {
        try this.updateStatus("Product is packaged") {
            Assert.ok(false, "Not Distributor must be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only distributor can update from Created (packaging) state", "Expected revert reason mismatch");
        }
    }

    /// #sender: account(1)
    function testDistributorUpdate() public {
        this.updateStatus("Product is packaged");
        
        string memory state = this.getCurrentState();
        Assert.equal(state, "Packaged", "State should be Packaged after distributor update");

        Assert.equal(this.getRewardBalance(msg.sender), 1 ether, "Distributor should be rewarded");
    }
    
    /// #sender: account(2)
    function testRetailerUpdate() public {
        this.updateStatus("Product is shipped");
        
        string memory state = this.getCurrentState();
        Assert.equal(state, "Shipped", "State should be Shipped after retailer update");

        Assert.equal(this.getRewardBalance(msg.sender), 1 ether, "Retailer should be rewarded");
    }
    
    /// #sender: account(3)
    function testConsumerUpdate() public {
        this.updateStatus("Product is delivered");
        
        string memory state = this.getCurrentState();
        Assert.equal(state, "Delivered", "State should be Delivered after consumer update");

        Assert.equal(this.getRewardBalance(msg.sender), 1 ether, "Consumer should be rewarded");
    }

    function testGetHistory() public {
        string[] memory productHistory = this.getHistory();
        Assert.equal(productHistory[0], "Product is created", "History 0 is modified");
        Assert.equal(productHistory[1], "Product is packaged", "History 1 is modified");
        Assert.equal(productHistory[2], "Product is shipped", "History 2 is modified");
        Assert.equal(productHistory[3], "Product is delivered", "History 3 is modified");
    }
}