// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/Question_1.sol";

contract SupplyChainTrackerTest is SupplyChainTracker { 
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
    
    function beforeEach() public {
        while (productsStatusList.length > 0) {
            productsStatusList.pop();
        }
        balances[manufacturer] = 0;
        balances[distributor] = 0;
        balances[retailer] = 0;
        balances[nonParticipant] = 0;
    }

    function testConstructorSetsRoles() public {
        Assert.equal(uint(addressRoleMap[manufacturer]), 0, "Manufacturer=0");
        Assert.equal(uint(addressRoleMap[distributor]), 1, "Distributor=1");
        Assert.equal(uint(addressRoleMap[retailer]), 2, "Retailer=2");
        Assert.equal(uint(addressRoleMap[nonParticipant]), 0, "Non=0");
    }

    /// #sender: account-0
    function testUpdateStatusForManufacturer() public {
        updateStatus("Packaged");
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 1, "Length=1");
        Assert.equal(keccak256(abi.encodePacked(actual[0])), keccak256(abi.encodePacked("Packaged")), "Status=Packaged");
        Assert.equal(balances[manufacturer], 1, "Reward+1");
    }

    /// #sender: account-1
    function testUpdateStatusForDistributor() public {
        updateStatus("Dispatched");
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 1, "Length=1");
        Assert.equal(keccak256(abi.encodePacked(actual[0])), keccak256(abi.encodePacked("Dispatched")), "Status=Dispatched");
        Assert.equal(balances[distributor], 1, "Reward+1");
    }

    /// #sender: account-2
    function testUpdateStatusForRetailer() public {
        updateStatus("Delivered");
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 1, "Length=1");
        Assert.equal(keccak256(abi.encodePacked(actual[0])), keccak256(abi.encodePacked("Delivered")), "Status=Delivered");
        Assert.equal(balances[retailer], 1, "Reward+1");
    }

    /// #sender: account-0
    function testUpdateStatusEmptyString() public {
        SupplyChainTracker sct = new SupplyChainTracker(manufacturer, distributor, retailer);
        try sct.updateStatus("") {
            Assert.ok(false, "Should revert");
        } catch Error(string memory reason) {
            Assert.equal(keccak256(abi.encodePacked(reason)), keccak256(abi.encodePacked("Status cannot be empty")), "Reason match");
        }
    }

    // Revert: Wrong role (external try)
    /// #sender: account-0
    function testUpdateStatusWrongRole() public {
        SupplyChainTracker sct = new SupplyChainTracker(manufacturer, distributor, retailer);
        try sct.updateStatus("Dispatched") {
            Assert.ok(false, "Should revert");
        } catch Error(string memory reason) {
            Assert.equal(keccak256(abi.encodePacked(reason)), keccak256(abi.encodePacked("Invalid role")), "Reason match");
        }
    }

    // Success: Unknown status (internal, default=0 match manufacturer)
    /// #sender: account-0
    function testUpdateStatusUnknownStatus() public {
        updateStatus("Unknown");
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 1, "Length=1");
        Assert.equal(keccak256(abi.encodePacked(actual[0])), keccak256(abi.encodePacked("Unknown")), "Status=Unknown");
    }

    // View: History empty
    function testGetHistoryEmpty() public {
        string[] memory actual = getHistory();
        Assert.equal(actual.length, 0, "Empty");
    }

    // View: Reward zero
    function testGetRewardBalanceZero() public {
        Assert.equal(getRewardBalance(nonParticipant), 0, "Non=0");
        Assert.equal(getRewardBalance(manufacturer), 0, "Initial=0");
    }
}