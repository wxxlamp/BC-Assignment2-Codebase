// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

// Remix unit testing library
import "remix_tests.sol";

// Import the contract under test
import "../contracts/SupplyChainTracker.sol";

contract SupplyChainTrackerTest {
    // The contract instance
    SupplyChainTracker tracker;

    // We'll choose simple addresses for the roles
    address manufacturer;
    address distributor;
    address retailer;
    address outsider;

    /// @dev Runs once before all tests
    function beforeAll() public {
        // In Remix tests, msg.sender is this test contract, so we make
        // this contract the manufacturer (an authorised caller).
        manufacturer = address(this);
        distributor  = address(0x1);
        retailer     = address(0x2);
        outsider     = address(0x3);
    }

    /// @dev Runs before each test, so every test starts with a fresh contract
    function beforeEach() public {
        tracker = new SupplyChainTracker(
            manufacturer,
            distributor,
            retailer
        );
    }

    function testConstructorSetsRolesAndAuthorisation() public {
        // Check stored roles
        Assert.equal(tracker.manufacturer(), manufacturer, "Manufacturer mismatch");
        Assert.equal(tracker.distributor(),  distributor,  "Distributor mismatch");
        Assert.equal(tracker.retailer(),     retailer,     "Retailer mismatch");

        // Check authorised mapping
        Assert.ok(tracker.isAuthorised(manufacturer), "Manufacturer should be authorised");
        Assert.ok(tracker.isAuthorised(distributor),  "Distributor should be authorised");
        Assert.ok(tracker.isAuthorised(retailer),     "Retailer should be authorised");
        Assert.ok(
            !tracker.isAuthorised(outsider),
            "Outsider should not be authorised"
        );

        // Constant getter (public constant REWARD_PER_UPDATE)
        uint256 rewardPerUpdate = tracker.REWARD_PER_UPDATE();
        Assert.equal(rewardPerUpdate, uint256(10), "REWARD_PER_UPDATE should be 10");
    }

    function testRewardBalanceInitiallyZero() public {
        // Any address with no updates should have zero rewards
        uint256 balManufacturer = tracker.getRewardBalance(manufacturer);
        uint256 balOutsider = tracker.getRewardBalance(outsider);

        Assert.equal(balManufacturer, uint256(0), "Initial manufacturer reward should be 0");
        Assert.equal(balOutsider, uint256(0), "Initial outsider reward should be 0");
    }

    function testUpdateStatusAddsHistoryAndReward() public {
        // Because manufacturer = address(this) and is authorised,
        // calling updateStatus from this test contract should succeed.
        tracker.updateStatus("Packaged");

        // Check history via getHistory()
        string[] memory history = tracker.getHistory();
        Assert.equal(history.length, uint256(1), "History length should be 1 after first update");
        Assert.equal(history[0], "Packaged", "First recorded status should be 'Packaged'");

        // Check reward balance for the caller (manufacturer)
        uint256 reward = tracker.getRewardBalance(manufacturer);
        uint256 rewardPerUpdate = tracker.REWARD_PER_UPDATE();
        Assert.equal(reward, rewardPerUpdate, "Reward after one update should equal REWARD_PER_UPDATE");
    }

    function testMultipleUpdatesAndOrdering() public {
        tracker.updateStatus("Packaged");
        tracker.updateStatus("Dispatched");
        tracker.updateStatus("Delivered");

        string[] memory history = tracker.getHistory();
        Assert.equal(history.length, uint256(3), "History length should be 3");

        Assert.equal(history[0], "Packaged",   "status[0] mismatch");
        Assert.equal(history[1], "Dispatched", "status[1] mismatch");
        Assert.equal(history[2], "Delivered",  "status[2] mismatch");

        // reward should be 3 * REWARD_PER_UPDATE
        uint256 reward = tracker.getRewardBalance(manufacturer);
        uint256 rewardPerUpdate = tracker.REWARD_PER_UPDATE();
        Assert.equal(
            reward,
            rewardPerUpdate * 3,
            "Reward after three updates should be 3 * REWARD_PER_UPDATE"
        );
    }

    function testEmptyStatusReverts() public {
        // updateStatus("") should revert due to `require(bytes(newStatus).length > 0, "empty status");`
        // In Remix tests, we detect revert using low-level call.
        (bool success, ) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "")
        );
        Assert.ok(!success, "Calling updateStatus with empty string should fail");
    }

    function testDuplicateConsecutiveStatusReverts() public {
        tracker.updateStatus("Packaged");

        // Second call with the same status should revert because of
        // "same as last status" check.
        (bool success, ) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "Packaged")
        );
        Assert.ok(!success, "Duplicate consecutive status should revert");
    }

    function testGetFullHistoryReturnsStructs() public {
        tracker.updateStatus("Packaged");
        tracker.updateStatus("Dispatched");

        // StatusEntry is defined inside SupplyChainTracker, so we refer to it as:
        SupplyChainTracker.StatusEntry[] memory entries = tracker.getFullHistory();

        Assert.equal(entries.length, uint256(2), "Full history length should be 2");

        // First entry
        Assert.equal(entries[0].status, "Packaged", "First struct status mismatch");
        Assert.equal(
            entries[0].updatedBy,
            manufacturer,
            "First struct updatedBy should be manufacturer (this contract)"
        );
        Assert.ok(entries[0].timestamp > 0, "First struct timestamp should be > 0");

        // Second entry
        Assert.equal(entries[1].status, "Dispatched", "Second struct status mismatch");
        Assert.equal(
            entries[1].updatedBy,
            manufacturer,
            "Second struct updatedBy should be manufacturer (this contract)"
        );
        Assert.ok(entries[1].timestamp >= entries[0].timestamp, "Timestamps should be non-decreasing");
    }
}