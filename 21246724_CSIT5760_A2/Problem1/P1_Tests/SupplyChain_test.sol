// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/Q1_SupplyChain.sol";
import "../contracts/TestHelpers.sol";

contract SupplyChainTest {
    SupplyChain supplyChain;

    SupplyChainProxy manufacturerProxy;
    SupplyChainProxy distributorProxy;
    SupplyChainProxy retailerProxy;
    SupplyChainProxy outsiderProxy;

    function beforeAll() public {
        manufacturerProxy = new SupplyChainProxy();
        distributorProxy = new SupplyChainProxy();
        retailerProxy = new SupplyChainProxy();
        outsiderProxy = new SupplyChainProxy();

        supplyChain = new SupplyChain(
            address(manufacturerProxy),
            address(distributorProxy),
            address(retailerProxy)
        );
    }

    function testConstructorRoles() public {
        Assert.equal(
            supplyChain.manufacturer(),
            address(manufacturerProxy),
            "Manufacturer address should match"
        );
        Assert.equal(
            supplyChain.distributor(),
            address(distributorProxy),
            "Distributor address should match"
        );
        Assert.equal(
            supplyChain.retailer(),
            address(retailerProxy),
            "Retailer address should match"
        );
    }

    function testOnlyAuthorizedCanUpdateStatus() public {
        // unauthorized proxy should fail
        try outsiderProxy.updateStatus(supplyChain, "Hacked") {
            Assert.ok(false, "Outsider should not be able to update status");
        } catch {
            // expected revert
        }

        // authorized proxies succeed
        manufacturerProxy.updateStatus(supplyChain, "Packaged");
        distributorProxy.updateStatus(supplyChain, "Dispatched");
        retailerProxy.updateStatus(supplyChain, "Delivered");

        string[] memory history = supplyChain.getHistory();
        Assert.equal(history.length, uint256(3), "History length should be 3");
        Assert.equal(history[0], "Packaged", "First status should be Packaged");
        Assert.equal(history[1], "Dispatched", "Second status should be Dispatched");
        Assert.equal(history[2], "Delivered", "Third status should be Delivered");
    }

    function testRewardBalances() public {
        uint256 mReward = supplyChain.getRewardBalance(address(manufacturerProxy));
        uint256 dReward = supplyChain.getRewardBalance(address(distributorProxy));
        uint256 rReward = supplyChain.getRewardBalance(address(retailerProxy));

        Assert.equal(mReward, uint256(1), "Manufacturer should have 1 reward point");
        Assert.equal(dReward, uint256(1), "Distributor should have 1 reward point");
        Assert.equal(rReward, uint256(1), "Retailer should have 1 reward point");
    }
}
