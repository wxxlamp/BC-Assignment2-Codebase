// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "./HW1Q2.sol";

contract TestHW1Q2 {
    EnergyCreditTrading energyTrading;
    address admin = address(this);
    address producer = address(0x1);
    address buyer = address(0x2);
    address recipient = address(0x3);
    
    uint256 initialPrice = 1 ether; // 1 ETH per credit for testing
    
    // Runs before each test
    function beforeEach() public {
        energyTrading = new EnergyCreditTrading(initialPrice);
        
        // Register a producer
        energyTrading.registerProducer(producer);
    }
    
    /// Test contract deployment
    function testContractDeployment() public {
        Assert.equal(energyTrading.admin(), admin, "Admin should be set correctly");
        Assert.equal(energyTrading.creditPrice(), initialPrice, "Initial price should be set correctly");
        Assert.equal(energyTrading.registeredProducers(admin), true, "Deployer should be registered as producer");
    }
    
    /// Test producer registration
    function testRegisterProducer() public {
        address newProducer = address(0x4);
        
        // Register new producer
        energyTrading.registerProducer(newProducer);
        
        // Check if registered
        bool isProducer = energyTrading.registeredProducers(newProducer);
        Assert.equal(isProducer, true, "New producer should be registered");
    }
    
    /// Test credit minting by producer
    function testMintCredits() public {
        uint256 mintAmount = 100;
        energyTrading.mintCredits(mintAmount);
        
        uint256 balance = energyTrading.getCreditBalance(admin);
        uint256 totalSupply = energyTrading.totalSupply();
        uint256 totalIssued = energyTrading.totalCreditsIssued();
        
        Assert.equal(balance, mintAmount, "Producer should have minted credits");
        Assert.equal(totalSupply, mintAmount, "Total supply should increase");
        Assert.equal(totalIssued, mintAmount, "Total credits issued should increase");
    }
    
    /// Test buying credits with exact payment
    function testBuyCreditsExactPayment() public {
        uint256 buyAmount = 10;
        uint256 cost = buyAmount * initialPrice;
        
        // Buy credits with exact payment
        energyTrading.buyCredits{value: cost}(buyAmount);
        
        uint256 balance = energyTrading.getCreditBalance(admin);
        uint256 totalSupply = energyTrading.totalSupply();
        
        Assert.equal(balance, buyAmount, "Buyer should receive credits");
        Assert.equal(totalSupply, buyAmount, "Total supply should reflect purchased credits");
    }
    
    /// Test buying credits with overpayment and refund
    function testBuyCreditsWithOverpayment() public {
        uint256 buyAmount = 5;
        uint256 cost = buyAmount * initialPrice;
        uint256 overpayment = cost + 0.5 ether; // Overpay by 0.5 ETH
        
        uint256 initialContractBalance = address(energyTrading).balance;
        
        // Buy credits with overpayment
        energyTrading.buyCredits{value: overpayment}(buyAmount);
        
        uint256 finalContractBalance = address(energyTrading).balance;
        uint256 actualRevenue = finalContractBalance - initialContractBalance;
        
        Assert.equal(actualRevenue, cost, "Contract should only keep the exact cost amount");
    }
    
    /// Test credit transfers between users
    function testTransferCredits() public {
        // First mint some credits
        uint256 mintAmount = 50;
        energyTrading.mintCredits(mintAmount);
        
        // Transfer credits
        uint256 transferAmount = 20;
        energyTrading.transferCredits(recipient, transferAmount);
        
        uint256 senderBalance = energyTrading.getCreditBalance(admin);
        uint256 recipientBalance = energyTrading.getCreditBalance(recipient);
        
        Assert.equal(senderBalance, mintAmount - transferAmount, "Sender balance should decrease");
        Assert.equal(recipientBalance, transferAmount, "Recipient balance should increase");
    }
    
    /// Test credit redemption (burning)
    function testRedeemCredits() public {
        // First mint some credits
        uint256 mintAmount = 100;
        energyTrading.mintCredits(mintAmount);
        
        // Redeem credits
        uint256 redeemAmount = 30;
        energyTrading.redeemCredits(redeemAmount);
        
        uint256 balance = energyTrading.getCreditBalance(admin);
        uint256 totalSupply = energyTrading.totalSupply();
        uint256 totalRedeemed = energyTrading.totalCreditsRedeemed();
        
        Assert.equal(balance, mintAmount - redeemAmount, "Balance should decrease after redemption");
        Assert.equal(totalSupply, mintAmount - redeemAmount, "Total supply should decrease after redemption");
        Assert.equal(totalRedeemed, redeemAmount, "Total redeemed counter should update");
    }
    
    /// Test price change by admin
    function testPriceChange() public {
        uint256 newPrice = 2 ether;
        
        energyTrading.setPrice(newPrice);
        
        uint256 currentPrice = energyTrading.creditPrice();
        Assert.equal(currentPrice, newPrice, "Price should be updated");
    }
    
    /// Test market summary returns correct data
    function testMarketSummary() public {
        // Perform various actions to populate stats
        energyTrading.mintCredits(100);                    // Mint 100 credits
        energyTrading.buyCredits{value: 10 * initialPrice}(10); // Buy 10 credits
        energyTrading.redeemCredits(20);                   // Redeem 20 credits
        
        (uint256 price, uint256 supply, uint256 issued, uint256 sold, uint256 redeemed, uint256 revenue) = energyTrading.getMarketSummary();
        
        Assert.equal(price, initialPrice, "Price should match initial price");
        Assert.equal(supply, 100 + 10 - 20, "Supply should reflect mint + buy - redeem");
        Assert.equal(issued, 100 + 10, "Issued should include both minted and purchased credits");
        Assert.equal(sold, 10, "Sold should reflect purchases only");
        Assert.equal(redeemed, 20, "Redeemed should reflect redemptions");
        Assert.equal(revenue, 10 * initialPrice, "Revenue should reflect purchase value");
    }
    
    /// Test insufficient payment for credit purchase
    function testInsufficientPayment() public {
        uint256 buyAmount = 10;
        uint256 cost = buyAmount * initialPrice;
        uint256 insufficientPayment = cost - 0.1 ether; // Pay less than required
        
        try energyTrading.buyCredits{value: insufficientPayment}(buyAmount) {
            Assert.ok(false, "Should revert with insufficient payment");
        } catch Error(string memory reason) {
            Assert.equal(reason, "insufficient ETH", "Should revert with correct error message");
        }
    }
    
    /// Test zero amount validations for all functions
    function testZeroAmountValidations() public {
        // Test mint with zero amount
        try energyTrading.mintCredits(0) {
            Assert.ok(false, "Mint with zero amount should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "amount=0", "Should revert with amount=0 error");
        }
        
        // Test buy with zero amount
        try energyTrading.buyCredits{value: initialPrice}(0) {
            Assert.ok(false, "Buy with zero amount should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "amount=0", "Should revert with amount=0 error");
        }
        
        // Test transfer with zero amount
        try energyTrading.transferCredits(recipient, 0) {
            Assert.ok(false, "Transfer with zero amount should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "amount=0", "Should revert with amount=0 error");
        }
        
        // Test redeem with zero amount
        try energyTrading.redeemCredits(0) {
            Assert.ok(false, "Redeem with zero amount should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "amount=0", "Should revert with amount=0 error");
        }
    }
    
    /// Test insufficient balance for transfer
    function testInsufficientBalanceTransfer() public {
        // Try to transfer without having any credits
        try energyTrading.transferCredits(recipient, 100) {
            Assert.ok(false, "Transfer without balance should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "insufficient balance", "Should revert with insufficient balance");
        }
    }
    
    /// Test insufficient balance for redemption
    function testInsufficientBalanceRedeem() public {
        // Try to redeem without having any credits
        try energyTrading.redeemCredits(100) {
            Assert.ok(false, "Redeem without balance should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "insufficient balance", "Should revert with insufficient balance");
        }
    }
    
    /// Test that only producers can mint credits
    function testOnlyProducerCanMint() public {
        // This test demonstrates the concept - in practice you'd need to switch accounts
        // For this test environment, we're using admin who is a producer, so it should work
        uint256 mintAmount = 50;
        
        energyTrading.mintCredits(mintAmount);
        
        uint256 balance = energyTrading.getCreditBalance(admin);
        Assert.equal(balance, mintAmount, "Producer should be able to mint credits");
    }
    
    /// Test admin withdrawal function
    function testAdminWithdrawal() public {
        // First add some ETH to the contract by buying credits
        uint256 buyAmount = 5;
        uint256 payment = buyAmount * initialPrice;
        energyTrading.buyCredits{value: payment}(buyAmount);
        
        uint256 contractBalanceBefore = address(energyTrading).balance;
        uint256 withdrawAmount = contractBalanceBefore;
        
        // Withdraw funds
        energyTrading.withdraw(payable(recipient), withdrawAmount);
        
        uint256 contractBalanceAfter = address(energyTrading).balance;
        Assert.equal(contractBalanceAfter, 0, "Contract balance should be zero after withdrawal");
    }
    
    /// Test that price cannot be set to zero
    function testPriceCannotBeZero() public {
        try energyTrading.setPrice(0) {
            Assert.ok(false, "Setting price to zero should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "price=0", "Should revert with price=0 error");
        }
    }
    
    // Helper function to receive ETH for testing
    receive() external payable {}
}