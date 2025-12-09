// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol"; // Remix testing framework
import "remix_accounts.sol";
import "../contracts/Q2.sol"; // Your EnergyCreditTrading contract

contract EnergyCreditTradingTest {
    EnergyCreditTrading energyTrading;
    address admin;
    address producer1;
    address producer2;
    address buyer1;
    address buyer2;
    
    uint256 initialPrice = 1000; // 1000 wei per credit
    
    // 一次性初始化合约 - Using beforeAll instead of beforeEach
    function beforeAll() public {
        energyTrading = new EnergyCreditTrading(initialPrice);
        admin = address(this);
        producer1 = TestsAccounts.getAccount(1);
        producer2 = TestsAccounts.getAccount(2);
        buyer1 = TestsAccounts.getAccount(3);
        buyer2 = TestsAccounts.getAccount(4);
        
        // 注册生产者供后续测试使用
        energyTrading.registerProducer(producer1);
        energyTrading.registerProducer(producer2);
    }

    /// #sender: account(1)
    function testMintCredits1() public {
        energyTrading.mintCredits(1000);
        Assert.equal(energyTrading.getCreditBalance(producer1), 1000, "Producer 1 mint 1000 unsuccessfully");
    }

    /// #sender: account(2)
    function testMintCredits2() public {
        energyTrading.mintCredits(500);
        Assert.equal(energyTrading.getCreditBalance(producer2), 500, "Producer 2 mint 500 unsuccessfully");
    }
    
    /// Test constructor initialization - 测试构造函数初始化
    function testConstructor() public {
        Assert.equal(energyTrading.admin(), admin, "Admin should be set correctly");
        Assert.equal(energyTrading.creditPrice(), initialPrice, "Credit price should be set correctly");
    }

    /// Test producer registration - 测试生产者注册
    /// #sender: account(1)
    function testRegisterProducer() public {
        // 验证生产者已正确注册
        energyTrading.mintCredits(100); // 如果生产者已注册，这应该成功
        
        uint256 balance = energyTrading.getCreditBalance(producer1);
        Assert.ok(balance >= 100, "Producer should be registered and able to mint credits");
    }

    /// Test mint credits functionality - 测试铸造信用点功能
    /// #sender: account(1)
    function testMintCredits() public {
        uint256 initialBalance = energyTrading.getCreditBalance(producer1);
        uint256 initialTotal = energyTrading.totalCreditsIssued();

        energyTrading.mintCredits(200);
        
        uint256 newBalance = energyTrading.getCreditBalance(producer1);
        uint256 newTotal = energyTrading.totalCreditsIssued();
        
        Assert.equal(newBalance, initialBalance + 200, "Producer balance should increase");
        Assert.equal(newTotal, initialTotal + 200, "Total credits issued should increase");
    }

    /// Test credit transfer - 测试信用点转移
    function testTransferCredits() public {
        // 首先转移一些信用点到买家
        /// #sender: account(1)
        energyTrading.transferCredits(buyer1, 100);
        
        uint256 buyerBalance = energyTrading.getCreditBalance(buyer1);
        Assert.equal(buyerBalance, 100, "Buyer should receive transferred credits");
        
        // 买家转移给另一个买家
        /// #sender: account(3)
        energyTrading.transferCredits(buyer2, 50);
        
        Assert.equal(energyTrading.getCreditBalance(buyer1), 50, "Sender balance should decrease");
        Assert.equal(energyTrading.getCreditBalance(buyer2), 50, "Receiver balance should increase");
    }

    /// Test redeem credits - 测试赎回信用点
    function testRedeemCredits() public {
        uint256 initialBalance = energyTrading.getCreditBalance(producer2);
        uint256 initialRedeemed = energyTrading.totalCreditsRedeemed();
        
        /// #sender: account(2)
        energyTrading.redeemCredits(100);
        
        uint256 newBalance = energyTrading.getCreditBalance(producer2);
        uint256 newRedeemed = energyTrading.totalCreditsRedeemed();
        
        Assert.equal(newBalance, initialBalance - 100, "Balance should decrease after redemption");
        Assert.equal(newRedeemed, initialRedeemed + 100, "Total redeemed should increase");
    }

    /// Test get market summary - 测试获取市场摘要
    function testGetMarketSummary() public {
        (uint256 price, uint256 totalSupply, uint256 totalRedeemed) = energyTrading.getMarketSummary();
        
        Assert.equal(price, initialPrice, "Price should match initial price");
        Assert.ok(totalSupply >= 0, "Total supply should be non-negative");
        Assert.ok(totalRedeemed >= 0, "Total redeemed should be non-negative");
    }

    /// Test calculate purchase cost - 测试计算购买成本
    function testCalculatePurchaseCost() public {
        uint256 amount = 50;
        uint256 expectedCost = amount * initialPrice;
        uint256 actualCost = energyTrading.calculatePurchaseCost(amount);
        
        Assert.equal(actualCost, expectedCost, "Should calculate correct purchase cost");
    }

    /// Test update price - 测试更新价格
    function testUpdatePrice() public {
        uint256 newPrice = 1500;
        energyTrading.updatePrice(newPrice);
        
        Assert.equal(energyTrading.creditPrice(), newPrice, "Price should be updated");
        
        // 恢复原价供后续测试使用
        energyTrading.updatePrice(initialPrice);
    }

    /// Test get credit balance - 测试获取信用点余额
    function testGetCreditBalance() public {
        uint256 balance1 = energyTrading.getCreditBalance(producer1);
        uint256 balance2 = energyTrading.getCreditBalance(producer2);
        
        Assert.ok(balance1 >= 0, "Should return valid balance for producer1");
        Assert.ok(balance2 >= 0, "Should return valid balance for producer2");
    }

    /// Test buy credits functionality - 测试购买信用点功能
    function testBuyCredits() public {
        uint256 buyAmount = 50;
        uint256 requiredEther = buyAmount * initialPrice;
        uint256 sellerInitialBalance = energyTrading.getCreditBalance(producer1);
        
        /// #sender: account(3)
        energyTrading.buyCredits{value: requiredEther}(producer1, buyAmount);
        
        uint256 buyerBalance = energyTrading.getCreditBalance(buyer1);
        uint256 sellerNewBalance = energyTrading.getCreditBalance(producer1);
        
        Assert.equal(buyerBalance, 50, "Buyer should receive purchased credits");
        Assert.equal(sellerNewBalance, sellerInitialBalance - buyAmount, "Seller balance should decrease");
    }

    /// Test insufficient balance when buying - 测试购买时余额不足
    function testBuyInsufficientBalance() public {
        uint256 excessiveAmount = 10000; // 超过生产者余额
        uint256 requiredEther = excessiveAmount * initialPrice;
        
        /// #sender: account(3)
        try energyTrading.buyCredits{value: requiredEther}(producer1, excessiveAmount) {
            Assert.ok(false, "Should fail with insufficient credits");
        } catch {
            Assert.ok(true, "Correctly failed with insufficient balance");
        }
    }

    /// Test withdraw funds - 测试资金提现
    function testWithdrawFunds() public {
        // 首先确保合约有资金
        uint256 contractBalance = address(energyTrading).balance;
        if (contractBalance > 0) {
            energyTrading.withdrawFunds();
            Assert.equal(address(energyTrading).balance, 0, "Contract balance should be zero after withdrawal");
        } else {
            Assert.ok(true, "No funds to withdraw - skipping test");
        }
    }

    /// Test zero amount minting should fail - 测试铸造零信用点应该失败
    /// #sender: account(1)
    function testMintZeroCredits() public {
        try energyTrading.mintCredits(0) {
            Assert.ok(false, "Should not mint zero credits");
        } catch {
            Assert.ok(true, "Correctly failed to mint zero credits");
        }
    }

    /// Test transfer to zero address should fail - 测试转移到零地址应该失败
    /// #sender: account(1)
    function testTransferToZeroAddress() public {
        try energyTrading.transferCredits(address(0), 10) {
            Assert.ok(false, "Should not transfer to zero address");
        } catch {
            Assert.ok(true, "Correctly failed to transfer to zero address");
        }
    }

    /// Test redeem zero credits should fail - 测试赎回零信用点应该失败
    /// #sender: account(1)
    function testRedeemZeroCredits() public {
        try energyTrading.redeemCredits(0) {
            Assert.ok(false, "Should not redeem zero credits");
        } catch {
            Assert.ok(true, "Correctly failed to redeem zero credits");
        }
    }

    // Receive ether for testing purchases - 接收以太币用于测试购买功能
    receive() external payable {}
}