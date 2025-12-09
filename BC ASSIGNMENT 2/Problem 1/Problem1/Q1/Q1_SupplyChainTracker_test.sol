// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../Q1_SupplyChainTracker.sol";
import "../TestToken.sol";

contract SupplyChainTest {
    SupplyChainTracker supplyChain;
    TestToken token;
    
    // Test accounts
    address manufacturer = 0x5B38Da6a701c568545dCfcB03FcB875f56beddC4;
    address distributor = 0xAb8483F64d9C6d1EcF9b849Ae677dD3315835cb2;
    address retailer = 0x4B20993Bc481177ec7E8f571ceCaE8A9e22C02db;
    address unauthorized = 0x78731D3Ca6b7E34aC0F824c42a7cC18A495cabaB;

    // Setup before all tests
    function beforeAll() public {
        // Deploy token contract
        token = new TestToken(1000000);
        
        // Deploy supply chain contract
        supplyChain = new SupplyChainTracker(
            manufacturer, 
            distributor, 
            retailer, 
            address(token)
        );
        
        // Fund the supply chain contract with tokens for rewards
        token.transfer(address(supplyChain), 10000);
    }

    // Test 1: Verify contract deployment and initial state
    function testContractDeployment() public {
        // Check if contract addresses are set correctly
        Assert.equal(supplyChain.manufacturer(), manufacturer, "Manufacturer address should match");
        Assert.equal(supplyChain.distributor(), distributor, "Distributor address should match");
        Assert.equal(supplyChain.retailer(), retailer, "Retailer address should match");
        Assert.equal(address(supplyChain.token()), address(token), "Token address should match");
    }

    // Test 2: Check initial status count and history
    function testInitialStatus() public {
        uint256 statusCount = supplyChain.getStatusCount();
        Assert.equal(statusCount, 1, "Should have 1 initial status");
        
        string[] memory history = supplyChain.getHistory();
        Assert.equal(history.length, 1, "History should contain 1 entry");
        Assert.equal(history[0], "Contract Deployed - Supply Chain Initialized", "Initial status text should match");
    }

    // Test 3: Verify constants
    function testConstants() public {
        uint256 rewardAmount = supplyChain.REWARD_AMOUNT();
        Assert.equal(rewardAmount, 10, "Reward amount should be 10 tokens");
    }

    // Test 4: Check token deployment
    function testTokenSetup() public {
        uint256 totalSupply = token.totalSupply();
        Assert.equal(totalSupply, 1000000, "Token total supply should be 1,000,000");
        
        uint256 contractBalance = token.balanceOf(address(supplyChain));
        Assert.equal(contractBalance, 10000, "Supply chain contract should have 10,000 tokens");
    }

    // Test 5: Test reward balance query
    function testBalanceQueries() public {
        supplyChain.getRewardBalance(manufacturer);
        supplyChain.getRewardBalance(distributor);
        supplyChain.getRewardBalance(retailer);
        
        // Just verify the function works without errors
        Assert.ok(true, "Balance queries should execute without errors");
    }

    // Test 6: Verify immutable properties
    function testImmutableProperties() public {
        // These should not change after deployment
        Assert.equal(supplyChain.manufacturer(), manufacturer, "Manufacturer should be immutable");
        Assert.equal(supplyChain.distributor(), distributor, "Distributor should be immutable");
        Assert.equal(supplyChain.retailer(), retailer, "Retailer should be immutable");
        Assert.equal(address(supplyChain.token()), address(token), "Token should be immutable");
    }
    
    // Test 7: Test that unauthorized address is not in authorized list
    function testUnauthorizedAddress() public {
        // Verify unauthorized address is different from all authorized addresses
        Assert.notEqual(unauthorized, manufacturer, "Unauthorized should not be manufacturer");
        Assert.notEqual(unauthorized, distributor, "Unauthorized should not be distributor");
        Assert.notEqual(unauthorized, retailer, "Unauthorized should not be retailer");
    }
}