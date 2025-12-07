// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/Q1/SupplyChainTracker.sol";
import "../helpers/RoleCaller.sol";

contract TestSupplyChainTracker {

    SupplyChainTracker tracker;

    RoleCaller manufacturerCaller;
    RoleCaller distributorCaller;
    RoleCaller retailerCaller;

    function beforeEach() public {
        manufacturerCaller = new RoleCaller();
        distributorCaller  = new RoleCaller();
        retailerCaller     = new RoleCaller();

        tracker = new SupplyChainTracker(
            address(manufacturerCaller),
            address(distributorCaller),
            address(retailerCaller)
        );
    }

    function testConstructor() public {
        Assert.equal(tracker.manufacturer(), address(manufacturerCaller), "manufacturer mismatch");
        Assert.equal(tracker.distributor(), address(distributorCaller), "distributor mismatch");
        Assert.equal(tracker.retailer(), address(retailerCaller), "retailer mismatch");
        Assert.equal(tracker.getStatusCount(), uint256(1), "initial count must be 1");
    }

    function testAuthorizedAddresses() public {
        address[] memory auth = tracker.getAuthorizedAddresses();
        Assert.equal(auth[0], address(manufacturerCaller), "auth0");
        Assert.equal(auth[1], address(distributorCaller), "auth1");
        Assert.equal(auth[2], address(retailerCaller), "auth2");
    }

    function testUpdateUnauthorized() public {
        (bool ok, ) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "Invalid")
        );
        Assert.ok(!ok, "unauthorized update must revert");
    }

    function testHistoryUpdate() public {
        distributorCaller.updateStatus(address(tracker), "Checked");
        Assert.equal(tracker.getStatusCount(), uint256(2), "history count wrong");
        Assert.equal(tracker.getCurrentStatus(), "Checked", "status mismatch");
    }

    function testRewardsIncrease() public {
        uint256 beforeReward = tracker.getRewardBalance(address(distributorCaller));
        distributorCaller.updateStatus(address(tracker), "Packed");
        uint256 afterReward = tracker.getRewardBalance(address(distributorCaller));
        Assert.equal(afterReward, beforeReward + tracker.REWARD_AMOUNT(), "reward mismatch");
    }

    function testContractInfo() public {
        (
            address m,
            address d,
            address r,
            uint256 reward,
            uint256 total
        ) = tracker.getContractInfo();

        Assert.equal(m, address(manufacturerCaller), "m");
        Assert.equal(d, address(distributorCaller), "d");
        Assert.equal(r, address(retailerCaller), "r");
        Assert.equal(reward, uint256(10), "reward");
        Assert.equal(total, uint256(1), "total");
    }
}
