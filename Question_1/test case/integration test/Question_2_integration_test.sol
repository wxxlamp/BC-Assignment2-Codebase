// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/Question_2.sol";

contract DecentralizedEnergyCreditTradingPlatformIntegrationTest {

    DecentralizedEnergyCreditTradingPlatform platform;
    address account0;
    address account1;
    address account2;

    function beforeAll() public {
        account0 = TestsAccounts.getAccount(0);
        account1 = TestsAccounts.getAccount(1);
        account2 = TestsAccounts.getAccount(2);
    }

    function beforeEach() public payable {
        // Create fresh contract instance with price=1
        platform = new DecentralizedEnergyCreditTradingPlatform(1);
    }

    /// #sender: account-0 (admin/producer)
    function testProducerRegisterMintTransfer() public {
        // Step 1: Register producer
        platform.registerProducer(account0);
        Assert.equal(true, platform.whitelist(account0), "producer should be registered");

        // Step 2: Producer mints 100 credits
        platform.registerProducer(address(this));
        platform.mintCredits(100);
        Assert.equal(100, platform.balanceOf(address(this)), "producer balance should be 100");
        Assert.equal(100, platform.totalSupplyAmount(), "total supply should be 100");

        // Step 3: Transfer 50 to buyer (account-1)
        platform.transferCredits(account1, 50);
        Assert.equal(50, platform.balanceOf(address(this)), "producer balance after transfer=50");
        Assert.equal(50, platform.balanceOf(account1), "buyer balance after transfer=50");
    }

    /// #sender: account-0 (admin)
    function testBuyerRedeemAndSummary() public {
        // Setup: Register producer and mint credits
        platform.registerProducer(address(this));
        platform.mintCredits(100);
        
        // Transfer 50 credits to buyer (account-1)
        platform.transferCredits(account1, 50);
        Assert.equal(50, platform.balanceOf(account1), "buyer should have 50 credits");
        Assert.equal(100, platform.totalSupplyAmount(), "total supply should be 100");
        
        // Simulate buyer redeeming by calling from platform
        // Since we can't switch sender easily, transfer back and redeem as test contract
        platform.transferCredits(address(this), 50);
        platform.redeemCredits(50);
        
        Assert.equal(0, platform.balanceOf(address(this)), "balance after redeem=0");
        Assert.equal(50, platform.totalSupplyAmount(), "total supply after redeem=50");
        Assert.equal(50, platform.totalRedeem(), "total redeem=50");

        // Market summary
        (uint256 price, uint256 supply, uint256 redeemed) = platform.getMarketSummary();
        Assert.equal(1, price, "summary price=1");
        Assert.equal(50, supply, "summary supply=50");
        Assert.equal(50, redeemed, "summary redeemed=50");
    }

    /// #sender: account-0
    /// #value: 100
    function testFullBuyerFlow() public payable {
        // Send ETH to platform for buying
        
        // Step 1: Buy 100 credits (cost=100 wei at price=1)
        platform.buyCredits{value: 100}(100);
        Assert.equal(100, platform.balanceOf(address(this)), "buyer balance=100");
        Assert.equal(100, platform.totalSupplyAmount(), "total supply=100");

        // Step 2: Transfer 50 to account-0
        platform.transferCredits(account0, 50);
        Assert.equal(50, platform.balanceOf(address(this)), "buyer balance after transfer=50");
        Assert.equal(50, platform.balanceOf(account0), "account0 received 50");

        // Step 3: Redeem remaining 50
        platform.redeemCredits(50);
        Assert.equal(0, platform.balanceOf(address(this)), "balance after redeem=0");
        Assert.equal(50, platform.totalSupplyAmount(), "supply after redeem=50");
        Assert.equal(50, platform.totalRedeem(), "redeem=50");
    }

    /// #sender: account-0
    function testFailInvalidFlow() public {
        // Fail case: Mint without register
        (bool success1, ) = address(platform).call(abi.encodeWithSignature("mintCredits(uint256)", 10));
        Assert.equal(false, success1, "mint without whitelist should revert");

        // Fail case: Transfer without balance
        (bool success2, ) = address(platform).call(abi.encodeWithSignature("transferCredits(address,uint256)", account1, 10));
        Assert.equal(false, success2, "transfer without balance should revert");

        // Fail case: Buy with insufficient ETH
        (bool success3, ) = address(platform).call{value: 0}(abi.encodeWithSignature("buyCredits(uint256)", 1));
        Assert.equal(false, success3, "buy insufficient ETH should revert");

        // Fail case: Redeem more than balance
        (bool success4, ) = address(platform).call(abi.encodeWithSignature("redeemCredits(uint256)", 10));
        Assert.equal(false, success4, "redeem > balance should revert");
    }

    /// #sender: account-0
    /// #value: 200
    function testPriceUpdateFlow() public payable {
        // Initial price=1
        Assert.equal(1, platform.preCreditPrice(), "initial price=1");

        // Admin updates price to 2
        platform.setPrice(2);
        Assert.equal(2, platform.preCreditPrice(), "price updated to 2");

        // Buy credits at new price (100 credits * 2 wei = 200 wei)
        platform.buyCredits{value: 200}(100);
        Assert.equal(100, platform.balanceOf(address(this)), "bought 100 credits at price 2");
        
        // Transfer to account-1
        platform.transferCredits(account1, 100);
        Assert.equal(100, platform.balanceOf(account1), "account-1 received 100 credits");
        
        // Admin updates price back to 1
        platform.setPrice(1);
        Assert.equal(1, platform.preCreditPrice(), "price updated back to 1");
    }

    /// #sender: account-0
    /// #value: 500
    function testCompleteWorkflow() public payable {
        // Complete integration test of all features
        
        // 1. Register producers
        platform.registerProducer(address(this));
        platform.registerProducer(account0);
        
        // 2. Mint credits as producer
        platform.mintCredits(200);
        Assert.equal(200, platform.balanceOf(address(this)), "minted 200 credits");
        
        // 3. Buy additional credits
        platform.buyCredits{value: 100}(100);
        Assert.equal(300, platform.balanceOf(address(this)), "total 300 credits after buy");
        
        // 4. Transfer to multiple accounts
        platform.transferCredits(account1, 100);
        platform.transferCredits(account2, 50);
        Assert.equal(150, platform.balanceOf(address(this)), "150 credits remaining");
        Assert.equal(100, platform.balanceOf(account1), "account1 has 100");
        Assert.equal(50, platform.balanceOf(account2), "account2 has 50");
        
        // 5. Redeem some credits
        platform.redeemCredits(50);
        Assert.equal(100, platform.balanceOf(address(this)), "100 credits after redeem");
        Assert.equal(50, platform.totalRedeem(), "50 credits redeemed");
        
        // 6. Check market summary
        (uint256 price, uint256 supply, uint256 redeemed) = platform.getMarketSummary();
        Assert.equal(1, price, "price is 1");
        Assert.equal(250, supply, "total supply is 250");
        Assert.equal(50, redeemed, "total redeemed is 50");
    }

    /// #sender: account-0
    function testMultipleProducersWorkflow() public {
        // Register multiple producers
        platform.registerProducer(address(this));
        platform.registerProducer(account0);
        platform.registerProducer(account1);
        
        // Producers mint credits
        platform.mintCredits(100);
        Assert.equal(100, platform.balanceOf(address(this)), "producer1 minted 100");
        
        // Transfer between producers
        platform.transferCredits(account0, 30);
        platform.transferCredits(account1, 20);
        
        Assert.equal(50, platform.balanceOf(address(this)), "producer1 has 50");
        Assert.equal(30, platform.balanceOf(account0), "producer2 has 30");
        Assert.equal(20, platform.balanceOf(account1), "producer3 has 20");
        
        // Check total supply
        Assert.equal(100, platform.totalSupplyAmount(), "total supply is 100");
    }
}