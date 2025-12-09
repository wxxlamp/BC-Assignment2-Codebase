// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../Q2_EnergtCreditTradingPlatform.sol";

contract EnergyCreditMarketTest {
    EnergyCreditMarketFinalPlus market;
    address admin;
    address producer1;
    address producer2;
    address buyer1;
    address buyer2;
    
    uint256 initialPrice = 0.01 ether;

    function beforeAll() public {
        admin = address(this);
        producer1 = address(0x1);
        producer2 = address(0x2);
        buyer1 = address(0x3);
        buyer2 = address(0x4);
        
        market = new EnergyCreditMarketFinalPlus(initialPrice);
    }

    // Test 1: Contract Initialization
    function testInitialization() public {
        Assert.equal(market.admin(), admin, "Admin should be set correctly");
        Assert.equal(market.pricePerCredit(), initialPrice, "Initial price should be set");
        Assert.equal(market.isPaused(), false, "System should not be paused initially");
    }

    // Test 2: Register Producer
    function testRegisterProducer() public {
        market.registerProducer(producer1);
        Assert.equal(market.isProducer(producer1), true, "Producer1 should be registered");
        Assert.equal(market.isProducer(producer2), false, "Producer2 should not be registered yet");
    }

    // Test 3: Credit Minting by Admin (default producer)
    function testMintCredits() public {
        uint256 initialBalance = market.getCreditBalance(admin);
        uint256 initialMinted = market.totalMinted();
        
        market.mintCredits(100);
        
        Assert.equal(market.getCreditBalance(admin), initialBalance + 100, "Admin balance should increase");
        Assert.equal(market.totalMinted(), initialMinted + 100, "Total minted should increase");
    }

    // Test 4: Purchase Credits
    function testBuyCredits() public payable {
        // First mint some credits
        market.mintCredits(200);
        
        uint256 amount = 50;
        uint256 cost = amount * initialPrice;
        
        uint256 initialBalance = market.getCreditBalance(address(this));
        uint256 initialSold = market.totalSold();
        
        market.buyCredits(amount);
        
        Assert.equal(market.getCreditBalance(address(this)), initialBalance + amount, "Buyer balance should increase");
        Assert.equal(market.totalSold(), initialSold + amount, "Total sold should increase");
    }

    // Test 5: Transfer Credits
    function testTransferCredits() public {
        // First give some credits to admin
        market.mintCredits(100);
        
        uint256 transferAmount = 30;
        uint256 initialFrom = market.getCreditBalance(admin);
        uint256 initialTo = market.getCreditBalance(buyer1);
        
        market.transferCredits(buyer1, transferAmount);
        
        Assert.equal(market.getCreditBalance(admin), initialFrom - transferAmount, "Sender balance should decrease");
        Assert.equal(market.getCreditBalance(buyer1), initialTo + transferAmount, "Receiver balance should increase");
    }

    // Test 6: Emergency Pause Functionality
    function testEmergencyPause() public {
        market.toggleEmergency(true);
        Assert.equal(market.isPaused(), true, "System should be paused");
        
        // Test that minting is not allowed when paused
        try market.mintCredits(10) {
            Assert.ok(false, "Should not be able to mint when paused");
        } catch {
            Assert.ok(true, "Cannot mint when system is paused");
        }
        
        market.toggleEmergency(false);
        Assert.equal(market.isPaused(), false, "System should be unpaused");
    }

    // Test 7: Invalid Amount Validation
    function testInvalidAmount() public {
        try market.mintCredits(0) {
            Assert.ok(false, "Should not allow zero amount");
        } catch {
            Assert.ok(true, "Zero amount properly rejected");
        }
    }

    // Test 8: Credit Redemption
    function testRedeemCredits() public {
        // First mint some credits
        market.mintCredits(100);
        
        uint256 initialBalance = market.getCreditBalance(admin);
        uint256 initialRedeemed = market.totalRedeemed();
        uint256 redeemAmount = 25;
        
        market.redeemCredits(redeemAmount);
        
        Assert.equal(market.getCreditBalance(admin), initialBalance - redeemAmount, "Balance should decrease after redemption");
        Assert.equal(market.totalRedeemed(), initialRedeemed + redeemAmount, "Total redeemed should increase");
    }

    // Test 9: Price Update by Admin
    function testPriceUpdate() public {
        uint256 newPrice = 0.02 ether;
        market.updatePrice(newPrice);
        
        Assert.equal(market.pricePerCredit(), newPrice, "Price should be updated");
    }

    // Test 10: Available Credits Calculation
    function testAvailableCredits() public {
        uint256 currentAmount = market.availableCredits();
        uint256 mintAmount = 150;
        uint256 redeemAmount = 50;
        
        market.mintCredits(mintAmount);
        uint256 availableAfterMint = market.availableCredits();

        
        Assert.equal(availableAfterMint, currentAmount + mintAmount, "Available credits should equal minted amount");
                
        market.redeemCredits(redeemAmount);
        uint256 availableAfterRedeem = market.availableCredits();
        Assert.equal(availableAfterRedeem, currentAmount + mintAmount - redeemAmount, "Available credits should decrease after redemption");
    }
}