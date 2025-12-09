const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");

describe("EnergyCreditMarket", function () {
  async function deployEnergyCreditMarketFixture() {
    const [admin, producer1, producer2, consumer1, consumer2] = await ethers.getSigners();
    
    const initialPrice = ethers.parseEther("0.01"); // 0.01 ETH per credit
    const EnergyCreditMarket = await ethers.getContractFactory("EnergyCreditMarket");
    const market = await EnergyCreditMarket.deploy(initialPrice);
    
    return { market, admin, producer1, producer2, consumer1, consumer2, initialPrice };
  }

  describe("Deployment", function () {
    it("Should set the right admin", async function () {
      const { market, admin } = await loadFixture(deployEnergyCreditMarketFixture);
      expect(await market.admin()).to.equal(admin.address);
    });

    it("Should set the correct initial price", async function () {
      const { market, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      expect(await market.pricePerCredit()).to.equal(initialPrice);
    });

    it("Should fail with zero initial price", async function () {
      const EnergyCreditMarket = await ethers.getContractFactory("EnergyCreditMarket");
      await expect(EnergyCreditMarket.deploy(0)).to.be.revertedWith("Price must be greater than zero");
    });
  });

  describe("Producer Registration", function () {
    it("Should allow admin to register a producer", async function () {
      const { market, producer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(market.registerProducer(producer1.address))
        .to.emit(market, "ProducerRegistered")
        .withArgs(producer1.address);
      
      expect(await market.registeredProducers(producer1.address)).to.be.true;
    });

    it("Should fail when non-admin tries to register producer", async function () {
      const { market, producer1, consumer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(
        market.connect(consumer1).registerProducer(producer1.address)
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("Should fail when registering zero address", async function () {
      const { market } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(
        market.registerProducer(ethers.ZeroAddress)
      ).to.be.revertedWith("Producer address cannot be zero");
    });

    it("Should fail when registering same producer twice", async function () {
      const { market, producer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await expect(
        market.registerProducer(producer1.address)
      ).to.be.revertedWith("Producer already registered");
    });
  });

  describe("Credit Minting", function () {
    it("Should allow registered producer to mint credits", async function () {
      const { market, producer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      
      const mintAmount = 1000;
      await expect(market.connect(producer1).mintCredits(mintAmount))
        .to.emit(market, "CreditsMinted")
        .withArgs(producer1.address, mintAmount);
      
      expect(await market.creditBalances(producer1.address)).to.equal(mintAmount);
      expect(await market.totalSupply()).to.equal(mintAmount);
    });

    it("Should fail when unregistered producer tries to mint", async function () {
      const { market, producer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(
        market.connect(producer1).mintCredits(1000)
      ).to.be.revertedWith("Only registered producers can mint credits");
    });

    it("Should fail when minting zero credits", async function () {
      const { market, producer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await expect(
        market.connect(producer1).mintCredits(0)
      ).to.be.revertedWith("Amount must be greater than zero");
    });
  });

  describe("Credit Purchase", function () {
    it("Should allow consumer to buy credits", async function () {
      const { market, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      
      const buyAmount = 10;
      const totalCost = initialPrice * BigInt(buyAmount);
      
      await expect(
        market.connect(consumer1).buyCredits(buyAmount, { value: totalCost })
      ).to.emit(market, "CreditsPurchased")
        .withArgs(consumer1.address, buyAmount, totalCost);
      
      expect(await market.creditBalances(consumer1.address)).to.equal(buyAmount);
      expect(await market.totalSold()).to.equal(buyAmount);
    });

    it("Should refund excess payment", async function () {
      const { market, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      
      const buyAmount = 10;
      const totalCost = initialPrice * BigInt(buyAmount);
      const excessPayment = ethers.parseEther("1");
      
      const balanceBefore = await ethers.provider.getBalance(consumer1.address);
      const tx = await market.connect(consumer1).buyCredits(buyAmount, { value: totalCost + excessPayment });
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;
      const balanceAfter = await ethers.provider.getBalance(consumer1.address);
      
      expect(balanceBefore - balanceAfter).to.be.closeTo(totalCost + gasUsed, ethers.parseEther("0.001"));
    });

    it("Should fail with insufficient payment", async function () {
      const { market, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      
      const buyAmount = 10;
      const insufficientPayment = initialPrice * BigInt(buyAmount) - BigInt(1);
      
      await expect(
        market.connect(consumer1).buyCredits(buyAmount, { value: insufficientPayment })
      ).to.be.revertedWith("Insufficient payment");
    });

    it("Should fail when insufficient credits available", async function () {
      const { market, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(100);
      
      const buyAmount = 200;
      const totalCost = initialPrice * BigInt(buyAmount);
      
      await expect(
        market.connect(consumer1).buyCredits(buyAmount, { value: totalCost })
      ).to.be.revertedWith("Insufficient credits available");
    });
  });

  describe("Credit Transfer", function () {
    it("Should allow credit transfer between users", async function () {
      const { market, producer1, consumer1, consumer2, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      
      const buyAmount = 100;
      const totalCost = initialPrice * BigInt(buyAmount);
      await market.connect(consumer1).buyCredits(buyAmount, { value: totalCost });
      
      const transferAmount = 30;
      await expect(
        market.connect(consumer1).transferCredits(consumer2.address, transferAmount)
      ).to.emit(market, "CreditsTransferred")
        .withArgs(consumer1.address, consumer2.address, transferAmount);
      
      expect(await market.creditBalances(consumer1.address)).to.equal(buyAmount - transferAmount);
      expect(await market.creditBalances(consumer2.address)).to.equal(transferAmount);
    });

    it("Should fail when transferring to zero address", async function () {
      const { market, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      await market.connect(consumer1).buyCredits(10, { value: initialPrice * BigInt(10) });
      
      await expect(
        market.connect(consumer1).transferCredits(ethers.ZeroAddress, 5)
      ).to.be.revertedWith("Cannot transfer to zero address");
    });

    it("Should fail with insufficient balance", async function () {
      const { market, producer1, consumer1, consumer2, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      await market.connect(consumer1).buyCredits(10, { value: initialPrice * BigInt(10) });
      
      await expect(
        market.connect(consumer1).transferCredits(consumer2.address, 20)
      ).to.be.revertedWith("Insufficient credits");
    });
  });

  describe("Credit Redemption", function () {
    it("Should allow users to redeem credits", async function () {
      const { market, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      
      const buyAmount = 100;
      await market.connect(consumer1).buyCredits(buyAmount, { value: initialPrice * BigInt(buyAmount) });
      
      const redeemAmount = 30;
      await expect(
        market.connect(consumer1).redeemCredits(redeemAmount)
      ).to.emit(market, "CreditsRedeemed")
        .withArgs(consumer1.address, redeemAmount);
      
      expect(await market.creditBalances(consumer1.address)).to.equal(buyAmount - redeemAmount);
      expect(await market.totalRedeemed()).to.equal(redeemAmount);
    });

    it("Should fail with insufficient balance", async function () {
      const { market, consumer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(
        market.connect(consumer1).redeemCredits(10)
      ).to.be.revertedWith("Insufficient credits");
    });
  });

  describe("Price Update", function () {
    it("Should allow admin to update price", async function () {
      const { market } = await loadFixture(deployEnergyCreditMarketFixture);
      
      const newPrice = ethers.parseEther("0.02");
      await expect(market.updatePrice(newPrice))
        .to.emit(market, "PriceUpdated")
        .withArgs(newPrice);
      
      expect(await market.pricePerCredit()).to.equal(newPrice);
    });

    it("Should fail when non-admin tries to update price", async function () {
      const { market, consumer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(
        market.connect(consumer1).updatePrice(ethers.parseEther("0.02"))
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("Should fail with zero price", async function () {
      const { market } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(
        market.updatePrice(0)
      ).to.be.revertedWith("Price must be greater than zero");
    });
  });

  describe("Fund Withdrawal", function () {
    it("Should allow admin to withdraw funds", async function () {
      const { market, admin, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(1000);
      await market.connect(consumer1).buyCredits(100, { value: initialPrice * BigInt(100) });
      
      const contractBalance = await ethers.provider.getBalance(market.target);
      const adminBalanceBefore = await ethers.provider.getBalance(admin.address);
      
      const tx = await market.withdrawFunds();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;
      
      const adminBalanceAfter = await ethers.provider.getBalance(admin.address);
      
      expect(adminBalanceAfter).to.equal(adminBalanceBefore + contractBalance - gasUsed);
      expect(await ethers.provider.getBalance(market.target)).to.equal(0);
    });

    it("Should fail when non-admin tries to withdraw", async function () {
      const { market, consumer1 } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await expect(
        market.connect(consumer1).withdrawFunds()
      ).to.be.revertedWith("Only admin can perform this action");
    });
  });

  describe("Integration Tests", function () {
    it("Should handle complete workflow: register, mint, buy, transfer, redeem", async function () {
      const { market, producer1, consumer1, consumer2, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      // Register producer
      await market.registerProducer(producer1.address);
      
      // Mint credits
      await market.connect(producer1).mintCredits(1000);
      expect(await market.totalSupply()).to.equal(1000);
      
      // Buy credits
      await market.connect(consumer1).buyCredits(100, { value: initialPrice * BigInt(100) });
      expect(await market.totalSold()).to.equal(100);
      
      // Transfer credits
      await market.connect(consumer1).transferCredits(consumer2.address, 30);
      expect(await market.creditBalances(consumer1.address)).to.equal(70);
      expect(await market.creditBalances(consumer2.address)).to.equal(30);
      
      // Redeem credits
      await market.connect(consumer2).redeemCredits(10);
      expect(await market.totalRedeemed()).to.equal(10);
      expect(await market.creditBalances(consumer2.address)).to.equal(20);
    });

    it("Should track market summary correctly", async function () {
      const { market, producer1, consumer1, initialPrice } = await loadFixture(deployEnergyCreditMarketFixture);
      
      await market.registerProducer(producer1.address);
      await market.connect(producer1).mintCredits(500);
      await market.connect(consumer1).buyCredits(50, { value: initialPrice * BigInt(50) });
      await market.connect(consumer1).redeemCredits(10);
      
      const [price, supply, redeemed] = await market.getMarketSummary();
      
      expect(price).to.equal(initialPrice);
      expect(supply).to.equal(500);
      expect(redeemed).to.equal(10);
    });
  });
});
