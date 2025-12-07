const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("RenewableEnergyCreditMarket", function () {
  let market;
  let admin;
  let producer1;
  let producer2;
  let buyer;
  const INITIAL_PRICE = ethers.parseEther("0.01"); // 0.01 ETH per credit
  const CREDIT_AMOUNT = 100;

  before(async function () {
    [admin, producer1, producer2, buyer] = await ethers.getSigners();

    // 部署合约
    const Market = await ethers.getContractFactory("RenewableEnergyCreditMarket");
    market = await Market.connect(admin).deploy(INITIAL_PRICE);
    await market.waitForDeployment();
  });

  // ========== 管理员功能测试 ==========
  describe("Admin Functions", function () {
    it("Should set admin correctly in constructor", async function () {
      expect(await market.admin()).to.equal(admin.address);
    });

    it("Should allow admin to register producers", async function () {
      await expect(market.connect(admin).registerProducer(producer1.address))
        .to.emit(market, "ProducerRegistered")
        .withArgs(producer1.address);
      expect(await market.isProducer(producer1.address)).to.be.true;
    });

    it("Should prevent non-admin from registering producers", async function () {
      await expect(
        market.connect(buyer).registerProducer(producer2.address)
      ).to.be.revertedWith("Only admin can call this function");
    });

    it("Should prevent duplicate producer registration", async function () {
      await expect(
        market.connect(admin).registerProducer(producer1.address)
      ).to.be.revertedWith("Producer already registered");
    });

    it("Should allow admin to set new price", async function () {
      const newPrice = ethers.parseEther("0.02");
      await market.connect(admin).setPrice(newPrice);
      expect(await market.pricePerCredit()).to.equal(newPrice);
    });
  });

  // ========== 生产者功能测试 ==========
  describe("Producer Functions", function () {
    before(async function () {
      // 注册第二个生产者
      await market.connect(admin).registerProducer(producer2.address);
    });

    it("Should allow producers to mint credits", async function () {
      await expect(market.connect(producer2).mintCredits(CREDIT_AMOUNT))
        .to.emit(market, "CreditsMinted")
        .withArgs(producer2.address, CREDIT_AMOUNT);
      expect(await market.balances(producer2.address)).to.equal(CREDIT_AMOUNT);
      expect(await market.totalSupply()).to.equal(CREDIT_AMOUNT);
    });

    it("Should prevent non-producers from minting", async function () {
      await expect(
        market.connect(buyer).mintCredits(CREDIT_AMOUNT)
      ).to.be.revertedWith("Only registered producers can mint credits");
    });

    it("Should prevent minting zero credits", async function () {
      await expect(
        market.connect(producer2).mintCredits(0)
      ).to.be.revertedWith("Amount must be positive");
    });
  });

  // ========== 购买功能测试 ==========
  describe("Buy Credits", function () {
    it("Should allow buying credits with correct ETH amount", async function () {
      const amount = 10;
      const totalCost = (await market.pricePerCredit()) * BigInt(amount);

      await expect(
        market.connect(buyer).buyCredits(amount, { value: totalCost })
      )
        .to.emit(market, "CreditsPurchased")
        .withArgs(buyer.address, amount);
      expect(await market.balances(buyer.address)).to.equal(amount);
    });

    it("Should return excess ETH", async function () {
      const amount = 5;
      const price = await market.pricePerCredit();
      const totalCost = price * BigInt(amount);
      const excessETH = ethers.parseEther("0.005");

      // 获取买家初始余额
      const initialBalance = await ethers.provider.getBalance(buyer.address);

      // 执行购买（包含多余ETH）
      const tx = await market.connect(buyer).buyCredits(amount, {
        value: totalCost + excessETH
      });
      const receipt = await tx.wait();

      // 计算Gas费用
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      // 检查最终余额 = 初始余额 - totalCost - gasUsed
      const finalBalance = await ethers.provider.getBalance(buyer.address);
      expect(initialBalance - finalBalance - gasUsed).to.equal(totalCost);
    });

    it("Should revert if insufficient ETH sent", async function () {
      const amount = 5;
      const insufficientETH = (await market.pricePerCredit()) * BigInt(amount) - 1n;

      await expect(
        market.connect(buyer).buyCredits(amount, { value: insufficientETH })
      ).to.be.revertedWith("Insufficient ETH sent");
    });

    it("Should revert if buying zero credits", async function () {
      await expect(
        market.connect(buyer).buyCredits(0, { value: 0 })
      ).to.be.revertedWith("Amount must be positive");
    });
  });

  // ========== 转账功能测试 ==========
  describe("Transfer Credits", function () {
    it("Should revert if transferring to zero address", async function () {
      await expect(
        market.connect(buyer).transferCredits(ethers.ZeroAddress, 5)
      ).to.be.revertedWith("Invalid recipient");
    });

    it("Should revert if insufficient balance", async function () {
      await expect(
        market.connect(buyer).transferCredits(producer2.address, 1000)
      ).to.be.revertedWith("Insufficient balance");
    });
  });

  // ========== 赎回功能测试 ==========
  describe("Redeem Credits", function () {
    it("Should revert if redeeming more than balance", async function () {
      await expect(
        market.connect(buyer).redeemCredits(1000)
      ).to.be.revertedWith("Insufficient balance");
    });
  });

  // ========== 市场概况测试 ==========
  describe("Market Summary", function () {
    it("Should return correct market summary", async function () {
      const [price, supply, redeemed] = await market.getMarketSummary();
      expect(price).to.equal(await market.pricePerCredit());
      expect(supply).to.equal(await market.totalSupply());
      expect(redeemed).to.equal(await market.totalRedeemed());
    });
  });
});