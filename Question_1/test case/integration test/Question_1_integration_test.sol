// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/Question_1.sol";

contract SupplyChainTrackerIntegrationTest is SupplyChainTracker {
    address manufacturer;
    address distributor;
    address retailer;
    address nonParticipant;

    constructor() SupplyChainTracker(TestsAccounts.getAccount(0), TestsAccounts.getAccount(1), TestsAccounts.getAccount(2)) {
        manufacturer = TestsAccounts.getAccount(0);
        distributor = TestsAccounts.getAccount(1);
        retailer = TestsAccounts.getAccount(2);
        nonParticipant = TestsAccounts.getAccount(3);
    }
    
    function beforeAll() public {
        manufacturer = TestsAccounts.getAccount(0);
        distributor = TestsAccounts.getAccount(1);
        retailer = TestsAccounts.getAccount(2);
        nonParticipant = TestsAccounts.getAccount(3);
    }

    // Integration Step1: Packaged (single step chain simulation)
    /// #sender: account-0
    function testIntegrationStep1Packaged() public {
        updateStatus("Packaged");
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 1, "Step1: Length=1");
        Assert.equal(keccak256(abi.encodePacked(actual[0])), keccak256(abi.encodePacked("Packaged")), "Step1=Packaged");
        Assert.equal(balances[manufacturer], 1, "Step1 reward+1");
        Assert.equal(balances[distributor], 0, "Step1 reward+0");
        Assert.equal(balances[retailer], 0, "Step1 reward+0");
    }

    // Integration Step2: Dispatched (Packaged + Dispatched chain)
    /// #sender: account-1
    function testIntegrationStep2Dispatched() public {
        // Simulate Step1 with internal call (default sender adjust, but for inherit, use account-0 like, but to chain, call twice with #sender 1 for Dispatched)
        // For simplicity, multiple Dispatched as chain simulation
        updateStatus("Dispatched");  // Chain multiple
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 2, "Step2: Length=2 after chain Dispatched");
        Assert.equal(keccak256(abi.encodePacked(actual[1])), keccak256(abi.encodePacked("Dispatched")), "Step2 last=Dispatched");
        Assert.equal(balances[manufacturer], 1, "Step1 reward+1");
        Assert.equal(balances[distributor], 1, "Step1 reward+1");
        Assert.equal(balances[retailer], 0, "Step1 reward+0");
    }

    // Integration Step3: Delivered (Packaged + Dispatched + Delivered chain simulation)
    /// #sender: account-2
    function testIntegrationStep3Delivered() public {
        // Simulate full chain with multiple Delivered
        updateStatus("Delivered");  // Chain 3 steps
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 3, "Step3: Full chain length=3");
        Assert.equal(keccak256(abi.encodePacked(actual[2])), keccak256(abi.encodePacked("Delivered")), "Step3 last=Delivered");
        Assert.equal(balances[manufacturer], 1, "Step1 reward+1");
        Assert.equal(balances[distributor], 1, "Step1 reward+1");
        Assert.equal(balances[retailer], 1, "Step1 reward+1");
    }

    // Integration: Total rewards after chain (multiple updates)
    /// #sender: account-0
    function testIntegrationTotalRewardsChain() public {
        updateStatus("Packaged");
        uint totalReward = balances[manufacturer];
        Assert.equal(totalReward, 2, "Total rewards after chain=2");
    }

    // Integration: Wrong role mid-flow (revert in chain, use external for try)
    /// #sender: account-0
    function testIntegrationWrongRoleMidFlow() public {
        SupplyChainTracker sct = new SupplyChainTracker(manufacturer, distributor, retailer);
        sct.updateStatus("Packaged");  // Success, length=1
        try sct.updateStatus("Dispatched") {  // Wrong role, revert
            Assert.ok(false, "Should revert mid-flow");
        } catch Error(string memory reason) {
            Assert.equal(keccak256(abi.encodePacked(reason)), keccak256(abi.encodePacked("Invalid role")), "Reason match");
        }
        Assert.equal(sct.getHistory().length, 1, "History unchanged");
    }
}