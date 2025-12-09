// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

import "remix_tests.sol";
import "./Q2_EnergyCredit.sol";

contract EnergyCreditTest {
    EnergyCreditMarket market;
    uint256 initialPrice = 10; 

    function beforeAll() public {
        // Deploy the contract with an initial price of 10 Wei
        market = new EnergyCreditMarket(initialPrice);
    }

    // Test 1: Check if the initial price is set correctly
    function checkInitialPrice() public {
        (uint256 price, , ) = market.getMarketSummary();
        Assert.equal(price, initialPrice, "Price should match initial setup");
    }

    // Test 2: Register a producer and mint credits
    function testRegisterAndMint() public {
        // 1. Register "this" contract as a producer (since deployer is admin)
        market.registerProducer(address(this));
        
        // 2. Mint 100 credits
        market.mintCredits(100);
        
        Assert.equal(market.balanceOf(address(this)), uint256(100), "Mint failed");
        Assert.equal(market.totalSupply(), uint256(100), "Total supply should increase");
    }

    // Test 3: Transfer credits
    function testTransfer() public {
        address receiver = address(0x123);
        // Transfer 40 credits from the 100 minted earlier
        market.transferCredits(receiver, 40);
        
        Assert.equal(market.balanceOf(address(this)), uint256(60), "Sender balance incorrect");
        Assert.equal(market.balanceOf(receiver), uint256(40), "Receiver balance incorrect");
    }
    
    // Test 4: Redeem (burn) credits
    function testRedeem() public {
        // Burn 10 credits
        market.redeemCredits(10);
        
        // 60 - 10 = 50 remaining
        Assert.equal(market.balanceOf(address(this)), uint256(50), "Balance after redeem wrong");
    }
}