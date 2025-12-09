// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../q2/TradePlatForm.sol";

contract TradePlatFormTest {
    address admin;
    address producer;
    address buyer;
    address unauthorized;


    TradePlatForm tradePlatform;

    uint256 constant INITIAL_PRICE = 1 wei;

    function beforeAll() public {
        admin = TestsAccounts.getAccount(0);
        producer = TestsAccounts.getAccount(1);
        buyer = TestsAccounts.getAccount(2);
        unauthorized = TestsAccounts.getAccount(3);
        tradePlatform = new TradePlatForm(INITIAL_PRICE);

    }

    function testConstructor() public {
        

        Assert.equal(tradePlatform.admin(), admin, "Admin should be acc0");

        Assert.equal(tradePlatform.pricePerCredit(), INITIAL_PRICE, "Initial price should be 1 wei");
    }

    function testRegisterProducer() public {

        tradePlatform.registerProducer(producer);


        Assert.equal(tradePlatform.isProducer(producer), true, "acc1 should be registered as producer");
    
        bool failed = false;
        try tradePlatform.registerProducer(producer) {
            failed = false;
        } catch Error(string memory) {
            failed = true;
        }
        Assert.ok(failed, "Duplicate producer registration should revert");
    }


    /// #sender: account-3  
    function testUnauthorizedRegisterProducer() public {
        bool failed = false;
        try tradePlatform.registerProducer(unauthorized) {
            failed = false;
        } catch Error(string memory) {
            failed = true;
        }
        Assert.ok(failed, "Unauthorized user should not register producer");
    }

    /// #sender: account-1  
    function testMintCredits() public {
        uint256 mintAmount = 100; 


        uint256 beforeMintBalance = tradePlatform.balanceOf(producer);

        uint256 beforeMintSupply = tradePlatform.totalSupply();

        tradePlatform.mintCredits(mintAmount);

        Assert.equal(
            tradePlatform.balanceOf(producer),
            beforeMintBalance + mintAmount,
            "Producer balance should increase by 100"
        );

        Assert.equal(
            tradePlatform.totalSupply(),
            beforeMintSupply + mintAmount,
            "Total supply should increase by 100"
        );
    }

    /// #sender: account-2  
    function testBuyCredits() public {
        uint256 buyAmount = 50;
        uint256 cost = buyAmount * INITIAL_PRICE; 

        tradePlatform.buyCredits{value: cost}(buyAmount);

        Assert.equal(tradePlatform.balanceOf(buyer), buyAmount, "Buyer should have 50 credits");
        Assert.equal(tradePlatform.totalSold(), buyAmount, "Total sold should be 50");
        Assert.equal(tradePlatform.totalSupply(), 50, "Total supply should be 50");
    }


    /// #sender: account-2  
    function testRedeemCredits() public {
        uint256 redeemAmount = 20; 
        uint256 redeemEth = redeemAmount * INITIAL_PRICE; 

        uint256 beforeRedeemEth = buyer.balance;
        uint256 beforeRedeemCredit = tradePlatform.balanceOf(buyer);

        tradePlatform.redeemCredits(redeemAmount);

        Assert.equal(
            tradePlatform.balanceOf(buyer),
            beforeRedeemCredit - redeemAmount,
            "Buyer credit balance should decrease by 20"
        );
        Assert.equal(tradePlatform.totalRedeemed(), redeemAmount, "Total redeemed should be 20");
    }


    function testChangePrice() public {
        uint256 newPrice = 2 wei; 

        tradePlatform.changePrice(newPrice);

        Assert.equal(tradePlatform.pricePerCredit(), newPrice, "Price should be updated to 2 wei");
        bool failed = false;
        try tradePlatform.changePrice(3 wei) {
            failed = false;
        } catch Error(string memory) {
            failed = true;
        }
        Assert.ok(failed, "Unauthorized user should not change price");
    }
}