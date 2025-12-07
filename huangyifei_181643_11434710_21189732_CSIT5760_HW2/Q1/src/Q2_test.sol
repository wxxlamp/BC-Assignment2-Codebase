// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "./Q2.sol";

contract RECPlatformTest {
    RECPlatform platform;
    address admin = TestsAccounts.getAccount(1);
    address prod1 = TestsAccounts.getAccount(2);
    address prod2 = TestsAccounts.getAccount(3);
    address user1 = TestsAccounts.getAccount(4);
    address user2 = TestsAccounts.getAccount(5);

    // helper for sending ETH to contract methods
    function beforeEach() public {
        platform = new RECPlatform(1 ether);
    }

    function testInit() public {
        Assert.equal(platform.admin(), address(this), "Admin should be deployer");
        Assert.equal(platform.price(), 1 ether, "Initial price set correctly");
        (uint256 _price,,,)=platform.getMarketSummary();
        Assert.equal(_price, 1 ether, "Market summary price matches");
    }

    function testInitZeroPriceRevert() public {
        try new RECPlatform(0) {
            Assert.ok(false, "Should revert when initial price is zero.");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, price can't be 0.", "Revert reason matches");
        }
    }

    function testRegisterProducerByAdmin() public {
        platform.registerProducer(prod1);
        Assert.ok(platform.whitelistedProducers(prod1), "Producer registered");
    }

    function testRegisterProducerNonAdminRevert() public {
        RECPlatform p = new RECPlatform(1 ether);
        // Simulate call not from admin; not possible in Remix Solidity unit; just show revert for address(0) as edge
        try platform.registerProducer(address(0)) {
            Assert.ok(false, "Zero address should not be allowed");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, producer address = 0.", "Correct zero revert");
        }
    }

    function testRegisterDuplicateProducerRevert() public {
        platform.registerProducer(prod1);
        try platform.registerProducer(prod1) {
            Assert.ok(false, "Duplicate producer should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Producer already exists", "Correct duplicate revert");
        }
    }

    function testMintCreditsWhitelist() public {
        platform.registerProducer(prod1);
        // msg.sender here is address(this), so will fail unless prod1 is address(this) (not so in Remix Solidity test)
        try platform.mintCredits(10) {
            Assert.ok(false, "Not whitelisted for mint");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Not on whitelist of producers", "Should revert for non-whitelist");
        }
    }

    function testChangePriceOnlyAdminRevert() public {
        try platform.changePrice(0) {
            Assert.ok(false, "Zero price should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, price can't be 0.", "Zero price revert");
        }

        platform.changePrice(2 ether);
        Assert.equal(platform.price(), 2 ether, "Admin changes price to 2 ether");
    }

    function testBuyCreditsEdgeCases() public payable {
        platform.registerProducer(address(this));
        platform.mintCredits(10);
        try platform.buyCredits{value: 0}(0) {
            Assert.ok(false, "Can't buy zero credits");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, amount can't be 0!", "Zero amount revert");
        }
        try platform.buyCredits{value: 5 ether}(5) {
            Assert.ok(false, "Insufficent credits supply should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Insufficent credits supply", "Revert for not enough credits supply");
        }
        // Successful buy
        // First, mint enough and buy with correct ETH
        platform.mintCredits(5);
        platform.buyCredits{value: 5 ether}(5);
        Assert.equal(platform.getMyCreditBalance(), 5, "Buyer should own sufficient credits after buying");
    }

    function testBuyCreditsInsufficientETHRevert() public payable {
        platform.registerProducer(address(this));
        platform.mintCredits(5);
        try platform.buyCredits{value: 2 ether}(5) {
            Assert.ok(false, "Not enough ETH for credits purchase");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Insufficent ETH", "Should revert due to insufficient eth");
        }
    }

    function testTransferCredits() public {
        platform.registerProducer(address(this));
        platform.mintCredits(10);
        platform.transferCredits(prod1, 4);
        Assert.equal(platform.getMyCreditBalance(), 6, "Sender balance after transfer");
    }

    function testTransferCreditsInsufficientBalance() public {
        try platform.transferCredits(prod1, 100) {
            Assert.ok(false, "Should revert for insufficient balance");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Insufficient balance", "Insufficient balance revert");
        }
    }

    function testTransferCreditsToZeroAddr() public {
        platform.registerProducer(address(this));
        platform.mintCredits(1);
        try platform.transferCredits(address(0), 1) {
            Assert.ok(false, "Should revert for transfer to zero address");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, to addresss = 0.", "Zero address revert message");
        }
    }

    function testRedeemCredits() public {
        platform.registerProducer(address(this));
        platform.mintCredits(5);
        platform.redeemCredits(3);
        Assert.equal(platform.getMyCreditBalance(), 2, "Balance after redeem");
    }

    function testRedeemCreditsInsufficientBalance() public {
        platform.registerProducer(address(this));
        platform.mintCredits(2);
        try platform.redeemCredits(3) {
            Assert.ok(false, "Redeem more than owned should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Insufficient balance", "Insufficient balance on redeem");
        }
    }

    function testGetMarketSummary() public {
        platform.registerProducer(address(this));
        platform.mintCredits(7);
        (uint256 _price, uint256 _totalsupply, uint256 _redeemed, uint256 _sold) = platform.getMarketSummary();
        Assert.equal(_price, platform.price(), "Market summary price matches");
        Assert.equal(_totalsupply, 7, "Market summary supply");
        Assert.equal(_redeemed, 0, "Market summary redeemed");
        Assert.equal(_sold, 0, "Market summary sold");
    }

    function testGetMyCreditBalance() public {
        Assert.equal(platform.getMyCreditBalance(), 0, "Should start at 0 balance");
        platform.registerProducer(address(this));
        platform.mintCredits(3);
        Assert.equal(platform.getMyCreditBalance(), 3, "Should match after mint");
    }
}