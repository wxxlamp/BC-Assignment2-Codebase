// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../MockERC20.sol";
import "../Q1_SupplyChainTracker.sol";

/// Test contract inherits the contract under test so that #sender works
contract SupplyChainTrackerTest is SupplyChainTracker {
    // Cannot use the name `token` because the parent contract already defines `token`
    MockERC20 public mock;

    address public manufacturerAddr;
    address public distributorAddr;
    address public retailerAddr;
    address public outsiderAddr;

    constructor()
        SupplyChainTracker(
            // manufacturer
            TestsAccounts.getAccount(1),
            // distributor
            TestsAccounts.getAccount(2),
            // retailer
            TestsAccounts.getAccount(3),
            // the IERC20 token address in the parent contract
            address(mock = new MockERC20())
        )
    {
        manufacturerAddr = TestsAccounts.getAccount(1);
        distributorAddr  = TestsAccounts.getAccount(2);
        retailerAddr     = TestsAccounts.getAccount(3);
        outsiderAddr     = TestsAccounts.getAccount(4);

        // Mint reward tokens to the reward pool (this token already comes from the parent contract)
        mock.mint(address(this), 1000);
    }

    function beforeAll() public {
        Assert.equal(
            mock.balanceOf(address(this)),
            1000,
            "Tracker should hold initial reward tokens"
        );
    }

    /// constructor correctness
    function testConstructorInitializedCorrectly() public {
        Assert.equal(manufacturer, manufacturerAddr, "Manufacturer incorrect");
        Assert.equal(distributor,  distributorAddr,  "Distributor incorrect");
        Assert.equal(retailer,    retailerAddr,     "Retailer incorrect");

        // getHistory is external, so call this.getHistory()
        string[] memory h = this.getHistory();
        Assert.equal(h.length, 1, "History length should be 1");
        Assert.equal(h[0], "Supply chain initialized", "History[0] mismatch");
    }

    /// #sender: account-1  => manufacturer
    function testManufacturerUpdateStatus() public {
        updateStatus("Manufactured Step 1");

        string[] memory h = this.getHistory();
        Assert.equal(h.length, 2, "History length should be 2");
        Assert.equal(h[1], "Manufactured Step 1", "History mismatch");

        uint256 bal = this.getRewardBalance(manufacturerAddr);
        Assert.equal(bal, 1, "Manufacturer should have 1 reward token");
    }

    /// #sender: account-2  => distributor
    function testDistributorUpdateStatus() public {
        updateStatus("Shipped");

        string[] memory h = this.getHistory();
        Assert.equal(h.length, 3, "History length should be 3");

        uint256 bal = this.getRewardBalance(distributorAddr);
        Assert.equal(bal, 1, "Distributor should have 1 reward token");
    }

    /// #sender: account-3  => retailer
    function testRetailerUpdate() public {
        updateStatus("Arrived to retailer");

        string[] memory h = this.getHistory();
        Assert.equal(h.length, 4, "History length should be 4");

        uint256 bal = this.getRewardBalance(retailerAddr);
        Assert.equal(bal, 1, "Retailer should have 1 reward token");
    }

    /// outsider should NOT update
    /// #sender is meaningless here because call() makes msg.sender = this contract
    function testUnauthorizedUpdateFails() public {
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("updateStatus(string)", "Fake update")
        );
        Assert.ok(!ok, "Outsider should NOT be able to update status");
    }

    /// Integration test:
    /// Previous tests have already made:
    /// - manufacturer update once
    /// - distributor update once
    /// - retailer update once
    ///
    /// Now manufacturer will update 3 more times.
    /// Check:
    /// - total history length becomes 7
    /// - manufacturer reward grows from 1 to 4
    /// #sender: account-1
    function testMultipleManufacturerUpdatesAccumulateRewards() public {
        // At this moment, based on previous tests, history should contain 4 entries:
        // ["init", "Manufactured Step 1", "Shipped", "Arrived to retailer"]
        string[] memory beforeHistory = this.getHistory();
        Assert.equal(beforeHistory.length, 4, "Pre-condition: history length should be 4 before integration test");

        // Three more updates
        updateStatus("M-Extra-1");
        updateStatus("M-Extra-2");
        updateStatus("M-Extra-3");

        // History should append 3 more entries
        string[] memory afterHistory = this.getHistory();
        Assert.equal(afterHistory.length, 7, "History length should be 7 after 3 extra manufacturer updates");

        // Manufacturer originally got 1 token in testManufacturerUpdateStatus
        // After 3 more updates, total should be 4
        uint256 bal = this.getRewardBalance(manufacturerAddr);
        Assert.equal(bal, 4, "Manufacturer should have 4 reward tokens after 4 total updates");
    }
}
