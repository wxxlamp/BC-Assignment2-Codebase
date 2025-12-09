// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/SupplyChain.sol";

contract SupplyChainTest {
    
    SupplyChain supplyChain;
    address manufacturer;
    address distributor;
    address retailer;
    address stranger;

    function beforeAll() public {
        manufacturer = TestsAccounts.getAccount(0);
        distributor  = TestsAccounts.getAccount(1);
        retailer     = TestsAccounts.getAccount(2);
        stranger     = TestsAccounts.getAccount(3);

        supplyChain = new SupplyChain(manufacturer, distributor, retailer);
    }

    function testInitialRolesCorrect() public {
        Assert.equal(supplyChain.manufacturer(), manufacturer, "Manufacturer wrong");
        Assert.equal(supplyChain.distributor(), distributor,   "Distributor wrong");
        Assert.equal(supplyChain.retailer(), retailer,         "Retailer wrong");
    }

    /// #sender: account-3
    function testOnlyAuthorizedCanUpdateStatus() public {
        try supplyChain.updateStatus("hack") {
            Assert.ok(false, "Stranger should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Not authorized", "Wrong revert message");
        }
    }

    /// #sender: account-0
    function testManufacturerCanUpdateAndGetReward() public {
        uint256 oldReward = supplyChain.getRewardBalance(manufacturer);
        supplyChain.updateStatus("Manufactured");
        uint256 newReward = supplyChain.getRewardBalance(manufacturer);
        Assert.equal(newReward, oldReward + 10, "Should get +10 reward");
    }

    /// #sender: account-1
    function testMultipleUpdatesAccumulateRewards() public {
        uint256 before = supplyChain.getRewardBalance(distributor);
        supplyChain.updateStatus("Shipped");
        supplyChain.updateStatus("In transit");
        uint256 after1 = supplyChain.getRewardBalance(distributor);
        Assert.equal(after1, before + 20, "Should accumulate +20 rewards");
    }

    /// #sender: account-2
    function testHistoryIsRecordedCorrectly() public {
        string[] memory before = supplyChain.getHistory();
        supplyChain.updateStatus("Sold to customer");
        string[] memory after1 = supplyChain.getHistory();
        Assert.equal(after1.length, before.length + 1, "History should grow");
        Assert.equal(after1[after1.length - 1], "Sold to customer", "Last record wrong");
    }


    function testFullSupplyChainFlow() public {
        supplyChain = new SupplyChain(manufacturer, distributor, retailer);

   
    }

    /// #sender: account-0
    function step1_manufacturer() public {
        supplyChain.updateStatus("Product manufactured");
    }

    /// #sender: account-1
    function step2_distributor() public {
        supplyChain.updateStatus("Product shipped");
    }

    /// #sender: account-2
    function step3_retailer() public {
        supplyChain.updateStatus("Product on shelf");
    }

    function checkIntegrationResult() public {
        string[] memory h = supplyChain.getHistory();
        Assert.equal(h.length, 3, "Should have 3 history records");
        Assert.equal(supplyChain.getRewardBalance(manufacturer), 10, "Manufacturer reward");
        Assert.equal(supplyChain.getRewardBalance(distributor),  10, "Distributor reward");
        Assert.equal(supplyChain.getRewardBalance(retailer),     10, "Retailer reward");
    }

    
    /// #sender: account-0
    function testRewardIsExactly10() public {
        supplyChain.updateStatus("final test");
        uint256 r = supplyChain.getRewardBalance(manufacturer);
        Assert.equal(r, 10, "Reward must be 10 ");
    }
}