// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/Question_2.sol";

contract DecentralizedEnergyCreditTradingPlatformTest is DecentralizedEnergyCreditTradingPlatform {

    constructor() DecentralizedEnergyCreditTradingPlatform(100) {  // Fixed initialPrice=100，無需輸入
    }

    function beforeEach() public {
        preCreditPrice = 1;  // Reset price
        // Reset state for isolation
        whitelist[TestsAccounts.getAccount(0)] = false;
        whitelist[TestsAccounts.getAccount(1)] = false;
        balanceOf[TestsAccounts.getAccount(0)] = 0;
        balanceOf[TestsAccounts.getAccount(1)] = 0;
        totalSupplyAmount = 0;
        totalRedeem = 0;
    }

    /// #sender: account-0
    function testRegisterProducer() public {
        registerProducer(TestsAccounts.getAccount(0));
        Assert.equal(true, whitelist[TestsAccounts.getAccount(0)], "should register producer");
    }

    /// #sender: account-0
    function testMintCreditsAfterRegister() public {
        registerProducer(TestsAccounts.getAccount(0));
        mintCredits(100);
        Assert.equal(100, balanceOf[TestsAccounts.getAccount(0)], "should mint credits");
        Assert.equal(100, totalSupplyAmount, "total supply should increase");
    }

    /// #sender: account-0  // Admin set price first
    function testSetPrice() public {
        setPrice(1);  // price=1 wei/credit
        Assert.equal(1, preCreditPrice, "price should be set to 1");
    }

    /// #sender: account-1
    /// #value: 1  // Send 1 wei with the tx
    function testBuyCredits() public payable {  // Payable to receive #value
        buyCredits(1);  // Direct call，msg.value=1 forwarded
        Assert.equal(1, balanceOf[TestsAccounts.getAccount(1)], "should buy 1 credit");
    }

    /// #sender: account-0  // Keep top-level sender as account-0 (has balance)
    function testTransferCredits() public {
        // Setup: register + mint to account-0
        registerProducer(TestsAccounts.getAccount(0));
        mintCredits(50);
        // Transfer from account-0 (msg.sender) to account-1
        transferCredits(TestsAccounts.getAccount(1), 50);
        // Assert
        Assert.equal(0, balanceOf[TestsAccounts.getAccount(0)], "sender balance should be 0");
        Assert.equal(50, balanceOf[TestsAccounts.getAccount(1)], "recipient should receive 50");
    }

    /// #sender: account-1
    /// #value: 1
    function testRedeemCredits() public payable {
        buyCredits(1);  // Buy first (price=1 from beforeEach, value=1 >=1)
        redeemCredits(1);
        // Assert
        Assert.equal(0, balanceOf[TestsAccounts.getAccount(1)], "balance should be 0 after redeem");
        Assert.equal(0, totalSupplyAmount, "total supply should decrease");
        Assert.equal(1, totalRedeem, "total redeem should increase");
    }

    /// #sender: account-1
    /// #value: 1
    function testGetMarketSummary() public payable {  // Make payable for buy setup
        buyCredits(1);  // Setup: buy then redeem
        redeemCredits(1);
        // Now check summary
        (uint256 price, uint256 supply, uint256 redeemed) = getMarketSummary();
        Assert.equal(1, price, "summary price should match");
        Assert.equal(0, supply, "summary supply should match");
        Assert.equal(1, redeemed, "summary redeemed should match");
    }

    /// #sender: account-1  // Non-admin
    function testFailRegisterNonAdmin() public {
        // Expect revert
        (bool success, ) = address(this).call(abi.encodeWithSignature("registerProducer(address)", TestsAccounts.getAccount(1)));
        Assert.equal(false, success, "non-admin should not register");
    }

    /// #sender: account-1
    /// #value: 0  // Insufficient
    function testFailBuyInsufficientETH() public payable {
        (bool success, ) = address(this).call{value: 0}(abi.encodeWithSignature("buyCredits(uint256)", 1));
        Assert.equal(false, success, "buy with insufficient ETH should revert");
    }

    /// #sender: account-1  // Non-whitelisted
    function testFailMintNonWhitelisted() public {
        (bool success, ) = address(this).call(abi.encodeWithSignature("mintCredits(uint256)", 10));
        Assert.equal(false, success, "non-whitelisted should not mint");
    }

    /// #sender: account-1
    function testFailRedeemInsufficient() public {
        (bool success, ) = address(this).call(abi.encodeWithSignature("redeemCredits(uint256)", 10));
        Assert.equal(false, success, "redeem > balance should revert");
    }

    /// #sender: account-1  // Non-admin
    function testFailSetPriceNonAdmin() public {
        // Non-admin tries to set price=5
        (bool success, ) = address(this).call(abi.encodeWithSignature("setPrice(uint256)", 5));
        Assert.equal(false, success, "non-admin should revert on setPrice");
    }

    /// #sender: account-0  // Admin
    function testFailSetPriceZero() public {
        // Admin tries to set price=0
        (bool success, ) = address(this).call(abi.encodeWithSignature("setPrice(uint256)", 0));
        Assert.equal(false, success, "setPrice to 0 should revert");
    }

    // Bonus: Positive case (admin set >0, for contrast)
    /// #sender: account-0  // Admin
    function testSetPricePositive() public {
        setPrice(10);  // Should pass
        Assert.equal(10, preCreditPrice, "price should update to 10");
    }

    /// #sender: account-0
    function testRegisterZeroAddress() public {
        (bool success, ) = address(this).call(
            abi.encodeWithSignature("registerProducer(address)", address(0))
        );
        Assert.equal(false, success, "register zero address should revert");
    }

    /// #sender: account-0
    function testMintZeroAmount() public {
        registerProducer(TestsAccounts.getAccount(0));
        (bool success, ) = address(this).call(
            abi.encodeWithSignature("mintCredits(uint256)", 0)
        );
        Assert.equal(false, success, "mint zero amount should revert");
    }

    /// #sender: account-1
    /// #value: 1
    function testBuyZeroAmount() public payable {
        (bool success, ) = address(this).call{value: msg.value}(
            abi.encodeWithSignature("buyCredits(uint256)", 0)
        );
        Assert.equal(false, success, "buy zero amount should revert");
    }

    /// #sender: account-0
    function testTransferZeroAmount() public {
        registerProducer(TestsAccounts.getAccount(0));
        mintCredits(50);
        
        (bool success, ) = address(this).call(
            abi.encodeWithSignature("transferCredits(address,uint256)", TestsAccounts.getAccount(1), 0)
        );
        Assert.equal(false, success, "transfer zero amount should revert");
    }

    /// #sender: account-0
    function testTransferToZeroAddress() public {
        registerProducer(TestsAccounts.getAccount(0));
        mintCredits(50);
        
        (bool success, ) = address(this).call(
            abi.encodeWithSignature("transferCredits(address,uint256)", address(0), 10)
        );
        Assert.equal(false, success, "transfer to zero address should revert");
    }

    /// #sender: account-0
    function testTransferInsufficientBalance() public {
        registerProducer(TestsAccounts.getAccount(0));
        mintCredits(10);
        
        (bool success, ) = address(this).call(
            abi.encodeWithSignature("transferCredits(address,uint256)", TestsAccounts.getAccount(1), 50)
        );
        Assert.equal(false, success, "transfer > balance should revert");
    }

    /// #sender: account-0
    function testMultipleMints() public {
        registerProducer(TestsAccounts.getAccount(0));
        
        // First mint
        mintCredits(100);
        Assert.equal(100, balanceOf[TestsAccounts.getAccount(0)], "first mint");
        Assert.equal(100, totalSupplyAmount, "supply after first mint");
        
        // Second mint
        mintCredits(50);
        Assert.equal(150, balanceOf[TestsAccounts.getAccount(0)], "mints accumulate");
        Assert.equal(150, totalSupplyAmount, "total supply accumulates");
    }

    /// #sender: account-1
    /// #value: 100
    function testBuyMultipleTimes() public payable {
        // First buy
        buyCredits(50);
        Assert.equal(50, balanceOf[TestsAccounts.getAccount(1)], "first buy");
        
        // Second buy
        buyCredits(50);
        Assert.equal(100, balanceOf[TestsAccounts.getAccount(1)], "buys accumulate");
        Assert.equal(100, totalSupplyAmount, "total supply after buys");
    }

    /// #sender: account-0
    function testInitialAdmin() public {
        Assert.equal(admin, TestsAccounts.getAccount(0), "admin should be deployer");
    }

    /// #sender: account-0
    function testInitialPrice() public {
        // Constructor set price=100, beforeEach resets to 1
        Assert.equal(1, preCreditPrice, "initial price after beforeEach");
    }

    /// #sender: account-0
    function testInitialSupply() public {
        Assert.equal(0, totalSupplyAmount, "initial supply is 0");
        Assert.equal(0, totalRedeem, "initial redeem is 0");
    }

    /// #sender: account-0
    function testProducerWhitelistStatus() public {
        // Before registration
        Assert.equal(false, whitelist[TestsAccounts.getAccount(1)], "not whitelisted initially");
        
        // After registration
        registerProducer(TestsAccounts.getAccount(1));
        Assert.equal(true, whitelist[TestsAccounts.getAccount(1)], "whitelisted after registration");
    }

    /// #sender: account-1
    /// #value: 10
    function testBuyWithExcessETH() public payable {
        // Price=1, send 10 wei, buy 5 credits
        // Excess 5 wei stays in contract
        uint256 initialBalance = address(this).balance;
        buyCredits(5);
        
        Assert.equal(5, balanceOf[TestsAccounts.getAccount(1)], "bought 5 credits");
        // Note: Cannot easily verify contract balance in Remix, but documented
    }
}
