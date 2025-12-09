// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.4.22 <0.9.0;

// This import is automatically injected by Remix
import "remix_tests.sol"; 

// This import is required to use custom transaction context
import "remix_accounts.sol";
import "../q1/Tracker.sol";

contract TrackerTest {
    
    address acc0; // manufacturer
    address acc1; // distributor
    address acc2; // retailer
    address acc3; // unauthorized user

    Tracker tracker;

    function beforeAll() public {
        acc0 = TestsAccounts.getAccount(0);
        acc1 = TestsAccounts.getAccount(1);
        acc2 = TestsAccounts.getAccount(2);
        acc3 = TestsAccounts.getAccount(3);

        tracker = new Tracker(acc0, acc1, acc2);
    }

    function testRolesAssignment() public {
        Assert.equal(tracker.manufacturer(), acc0, "Manufacturer should be acc0");
        Assert.equal(tracker.distributor(), acc1, "Distributor should be acc1");
        Assert.equal(tracker.retailer(), acc2, "Retailer should be acc2");
    }

    
    /// #sender: account-3
    function testUnauthorizedUpdate() public {
        bool failed = false;
        try tracker.updateStatus("Fake Update") {
            failed = false;
        } catch Error(string memory /*reason*/) {
            failed = true;
        }
        Assert.ok(failed, "Unauthorized update should revert");
    }
    
    
    function testMultipleUpdatesByManufacturer() public {
        tracker.updateStatus("Step 1");
        tracker.updateStatus("Step 2");
        string[] memory history = tracker.getHistory();
        Assert.equal(history.length, 2, "History should have 2 entries");
        Assert.equal(history[0], "Step 2", "Second entry should be 'Step 2'");
        Assert.equal(tracker.getRewardBalance(acc1), 20, "Manufacturer balance should be 20");
    }


}