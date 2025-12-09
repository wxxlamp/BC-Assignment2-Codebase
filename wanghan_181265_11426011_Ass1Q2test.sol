// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/CreditTrading.sol";

contract TestCreditTrading {
    CreditTrading credit;
    address admin = TestsAccounts.getAccount(0);
    address producer = TestsAccounts.getAccount(1);
    address buyer = TestsAccounts.getAccount(2);
    address user = TestsAccounts.getAccount(3);

    function beforeAll() public {
   
        credit = new CreditTrading(100);
    }

    function testInitialState() public {
        Assert.equal(credit.admin(), admin, "Admin should be deployer");
        Assert.equal(credit.initialPrice(), 100, "Wrong initial price");
        Assert.equal(credit.price(), 100, "Wrong current price");
    }

    /// #sender: account-0
    function testAdminCanRegisterProducer() public {
        credit.registerProducer(producer);
        Assert.equal(credit.registeredProducers(producer), true, "Register failed");
    }

    /// #sender: account-2
    function testNonAdminCannotRegister() public {
        try credit.registerProducer(user) {
            Assert.ok(false, "Non-admin should not register");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only admin can register producers", "Wrong error");
        }
    }

    /// #sender: account-1
    function testProducerCanMintCredits() public {
    
       // vm.prank(admin);
        credit.registerProducer(msg.sender);  // msg.sender 是 account-1

        credit.mintCredits(800);
        Assert.equal(credit.balances(msg.sender), 800, "Mint failed");
        Assert.equal(credit.totalSupply(), 800, "Total supply wrong");
    }

    /// #sender: account-2
    function testBuyCreditsExactAmount() public {
        credit.buyCredits{value: 500}(5);
        Assert.equal(credit.balances(msg.sender), 5, "Should get 5 credits");
    }

    /// #sender: account-2
    function testBuyWithExcessAndRefund() public {
        uint256 balanceBefore = msg.sender.balance;
        credit.buyCredits{value: 700}(5);  // 多付200
        uint256 balanceAfter = msg.sender.balance;

        Assert.equal(credit.balances(msg.sender), 5, "Credits wrong");
        Assert.equal(balanceBefore - balanceAfter, 500, "Should refund 200");
    }

    /// #sender: account-2
    function testTransferAndRedeem() public {
        credit.buyCredits{value: 1000}(10);
        credit.transferCredits(user, 4);
        credit.redeemCredits(3);

        Assert.equal(credit.balances(msg.sender), 3, "Balance wrong after redeem");
        Assert.equal(credit.totalRedeemed(), 3, "Redeemed count wrong");
    }
}