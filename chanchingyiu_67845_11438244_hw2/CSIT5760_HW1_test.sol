// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/CSIT5760_HW1_1.sol";

contract SupplyChainTrackerTest {
    SupplyChainTracker supplyChain;
    address manufacturer;
    address distributor;
    address retailer;
    address unauthorized;

    function setUp() public {
        manufacturer = address(0x1);
        distributor = address(0x2);
        retailer = address(0x3);
        unauthorized = address(0x4);

        supplyChain = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    // Test 1: Verify constructor sets correct roles
    function testConstructor() public {
        Assert.equal(
            supplyChain.manufacturer(),
            manufacturer,
            "Manufacturer not set correctly"
        );
        Assert.equal(
            supplyChain.distributor(),
            distributor,
            "Distributor not set correctly"
        );
        Assert.equal(
            supplyChain.retailer(),
            retailer,
            "Retailer not set correctly"
        );
    }

    // Test 2: Verify initial reward balances are zero
    function testInitialRewardBalances() public {
        Assert.equal(
            supplyChain.getRewardBalance(manufacturer),
            0,
            "Manufacturer reward balance not zero"
        );
        Assert.equal(
            supplyChain.getRewardBalance(distributor),
            0,
            "Distributor reward balance not zero"
        );
        Assert.equal(
            supplyChain.getRewardBalance(retailer),
            0,
            "Retailer reward balance not zero"
        );
        Assert.equal(
            supplyChain.getRewardBalance(unauthorized),
            0,
            "Unauthorized reward balance not zero"
        );
    }

    // Test 3: Verify initial history is empty
    function testInitialHistory() public {
        string[] memory history = supplyChain.getHistory();
        Assert.equal(
            history.length,
            0,
            "History should be empty initially"
        );
    }
}