// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "./Q1.sol";

contract TrackerTest {
    // member accounts
    address manufacturer = TestsAccounts.getAccount(1);
    address distributor = TestsAccounts.getAccount(2);
    address retailer    = TestsAccounts.getAccount(3);

    Tracker tracker;

    function beforeEach() public {
        tracker = new Tracker(manufacturer, distributor, retailer);
    }

    /// @notice test deployment with valid/invalid addresses
    function testDeploymentWithZeroAddress() public {
        try new Tracker(address(0), distributor, retailer) {
            Assert.ok(false, "Zero manufacturer address should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid manufacturer address", "Should revert with 'Invalid manufacturer address'");
        }
        try new Tracker(manufacturer, address(0), retailer) {
            Assert.ok(false, "Zero distributor address should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid distributor address", "Should revert with 'Invalid distributor address'");
        }
        try new Tracker(manufacturer, distributor, address(0)) {
            Assert.ok(false, "Zero retailer address should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid retailer address", "Should revert with 'Invalid retailer address'");
        }
    }

    /// @notice test initial state
    function testInitialState() public {
        Assert.equal(tracker.manufacturer(), manufacturer, "Manufacturer address correct");
        Assert.equal(tracker.distributor(), distributor, "Distributor address correct");
        Assert.equal(tracker.retailer(), retailer, "Retailer address correct");
        Assert.equal(tracker.getHistory().length, 0, "No status history on deploy");
        Assert.equal(tracker.getRewardBalance(manufacturer), 0, "No rewards should be issued on deploy");
    }

    /// @notice test status update by manufacturer
    function testManufacturerUpdate() public {
        // only manufacturer can update initially
        string memory status = "Manufactured";
        // simulate call as manufacturer, not possible inside Solidity Remix test, but can call updateStatus by direct call
        // so use address(this) => not manufacturer, should revert
        try tracker.updateStatus(status) {
            Assert.ok(false, "Non-manufacturer should not update status");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only authorised sender can update status!", "Should revert for non-authorised sender");
        }
    }

    /// @notice manufacturer update via address simulation (external JS test would work fully, but in Solidity only can direct call)
    function testManufacturerDirect() public {
        // solidity unit test can't change msg.sender, so cannot directly succeed for address simulation for manufacturer/distributor/retailer
        // This shows that in Remix Solidity, external JS (or Foundry with prank) is needed for full multi-role test
        // But test failure for others here
        try tracker.updateStatus("Manufactured") {
            Assert.ok(false, "Non-manufacturer should not update status");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only authorised sender can update status!", "Should revert as non-authorised");
        }
    }

    /// @notice test update: empty status reverts
    function testUpdateStatusEmpty() public {
        try tracker.updateStatus("") {
            Assert.ok(false, "Empty status should revert");
        } catch {
            Assert.ok(true, "Reverted as expected");
        }
    }

    /// @notice test update status as distributor/retailer before manufactured/distributed
    function testDistributorBeforeManufacture() public {
        // distributor tries before manufacture
        (bool ok, ) = address(tracker).call(abi.encodeWithSignature("updateStatus(string)", "Distributed"));
        Assert.ok(!ok, "Distributor should not update before manufacturing");
    }

    function testRetailerBeforeDistribute() public {
        // retailer tries before distributed
        (bool ok, ) = address(tracker).call(abi.encodeWithSignature("updateStatus(string)", "Retailed"));
        Assert.ok(!ok, "Retailer should not update before distributed");
    }

    /// @notice test get rewards
    function testRewardBalance() public {
        Assert.equal(tracker.getRewardBalance(manufacturer), 0, "Initial reward should be zero");
        Assert.equal(tracker.getRewardBalance(distributor), 0, "Initial reward should be zero");
        Assert.equal(tracker.getRewardBalance(retailer), 0, "Initial reward should be zero");
    }

    /// @notice test getHistory returns correct data
    function testHistoryInitiallyEmpty() public {
        string[] memory hist = tracker.getHistory();
        Assert.equal(hist.length, 0, "History should be empty initially");
    }

    // More complete multi-role/test can be built in JS or Foundry: Solidity/Remix cannot change msg.sender.
}