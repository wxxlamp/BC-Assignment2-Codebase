const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EnergyCreditTrading", function () {
  let EnergyCreditTrading;
  let energyTrading;
  let admin, producer1, producer2, buyer1, buyer2, other;

  beforeEach(async function () {
    [admin, producer1, producer2, buyer1, buyer2, other] = await ethers.getSigners();

    const initialPrice = ethers.parseEther("0.01"); // 0.01 ETH per credit
    EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
    energyTrading = await EnergyCreditTrading.deploy(initialPrice);
  });

  // Unit Tests
  describe("Deployment and Initialization", function () {
    it("Should set admin and initial price correctly", async function () {
      expect(await energyTrading.admin()).to.equal(admin.address);
      expect(await energyTrading.creditPrice()).to.equal(ethers.parseEther("0.01"));
    });

    it("Should set correct initial state", async function () {
      expect(await energyTrading.totalSupply()).to.equal(0);
      expect(await energyTrading.totalRedeemed()).to.equal(0);
      expect(await energyTrading.availableCredits()).to.equal(0);
    });
  });

  describe("Producer Registration Functionality", function () {
    it("Should allow admin to register producers", async function () {
      await expect(energyTrading.connect(admin).registerProducer(producer1.address))
        .to.emit(energyTrading, "ProducerRegistered");

      expect(await energyTrading.producers(producer1.address)).to.be.true;
    });

    it("Should reject producer registration by non-admin", async function () {
      await expect(
        energyTrading.connect(other).registerProducer(producer1.address)
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("Should reject registration of zero address producer", async function () {
      await expect(
        energyTrading.connect(admin).registerProducer(ethers.ZeroAddress)
      ).to.be.revertedWith("Invalid producer address");
    });

    it("Should prevent duplicate producer registration", async function () {
      await energyTrading.connect(admin).registerProducer(producer1.address);
      
      await expect(
        energyTrading.connect(admin).registerProducer(producer1.address)
      ).to.be.revertedWith("Producer already registered");
    });
  });

  describe("Credit Minting Functionality", function () {
    beforeEach(async function () {
      await energyTrading.connect(admin).registerProducer(producer1.address);
    });

    it("Should allow registered producers to mint credits", async function () {
      const amount = 1000n;
      
      await expect(energyTrading.connect(producer1).mintCredits(amount))
        .to.emit(energyTrading, "CreditsMinted")
        .withArgs(producer1.address, amount, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      expect(await energyTrading.creditBalances(producer1.address)).to.equal(amount);
      expect(await energyTrading.totalSupply()).to.equal(amount);
      expect(await energyTrading.availableCredits()).to.equal(amount);
    });

    it("Should reject credit minting by non-producers", async function () {
      await expect(
        energyTrading.connect(other).mintCredits(1000)
      ).to.be.revertedWith("Only registered producers can perform this action");
    });

    it("Should reject minting zero credits", async function () {
      await expect(
        energyTrading.connect(producer1).mintCredits(0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should correctly accumulate multiple mints", async function () {
      await energyTrading.connect(producer1).mintCredits(500);
      await energyTrading.connect(producer1).mintCredits(500);

      expect(await energyTrading.creditBalances(producer1.address)).to.equal(1000);
      expect(await energyTrading.totalSupply()).to.equal(1000);
      expect(await energyTrading.availableCredits()).to.equal(1000);
    });
  });

  describe("Credit Purchase Functionality", function () {
    beforeEach(async function () {
      await energyTrading.connect(admin).registerProducer(producer1.address);
      await energyTrading.connect(producer1).mintCredits(1000);
    });

    it("Should allow purchasing credits", async function () {
      const amount = 100n;
      const creditPrice = await energyTrading.creditPrice();
      const totalCost = amount * creditPrice;
      
      await expect(
        energyTrading.connect(buyer1).buyCredits(amount, { value: totalCost })
      )
        .to.emit(energyTrading, "CreditsPurchased")
        .withArgs(buyer1.address, amount, totalCost, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      expect(await energyTrading.creditBalances(buyer1.address)).to.equal(amount);
      expect(await energyTrading.availableCredits()).to.equal(900n);
    });

    it("Should refund excess payment amount", async function () {
      const amount = 100n;
      const creditPrice = await energyTrading.creditPrice();
      const totalCost = amount * creditPrice;
      const excessPayment = ethers.parseEther("0.1");
      
      const initialBalance = await ethers.provider.getBalance(buyer1.address);
      
      const tx = await energyTrading.connect(buyer1).buyCredits(amount, { 
        value: totalCost + excessPayment 
      });
      const receipt = await tx.wait();
      
      const gasUsed = receipt.gasUsed * receipt.gasPrice;
      const finalBalance = await ethers.provider.getBalance(buyer1.address);
      
      // Verify balance change (considering gas fees and refund)
      const balanceChange = initialBalance - finalBalance - gasUsed;
      expect(balanceChange).to.be.closeTo(
        totalCost,
        ethers.parseEther("0.001") // Allow small margin of error
      );
    });

    it("Should reject purchasing zero credits", async function () {
      await expect(
        energyTrading.connect(buyer1).buyCredits(0, { value: 0 })
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should reject purchasing more credits than available", async function () {
      const amount = 1500n; // Exceeds available 1000
      const creditPrice = await energyTrading.creditPrice();
      const totalCost = amount * creditPrice;
      
      await expect(
        energyTrading.connect(buyer1).buyCredits(amount, { value: totalCost })
      ).to.be.revertedWith("Insufficient credits available for sale");
    });

    it("Should reject purchases with insufficient payment", async function () {
      const amount = 100n;
      const creditPrice = await energyTrading.creditPrice();
      const totalCost = amount * creditPrice;
      const insufficientPayment = totalCost - ethers.parseEther("0.001");
      
      await expect(
        energyTrading.connect(buyer1).buyCredits(amount, { value: insufficientPayment })
      ).to.be.revertedWith("Insufficient Ether sent");
    });
  });

  describe("Credit Transfer Functionality", function () {
    beforeEach(async function () {
      await energyTrading.connect(admin).registerProducer(producer1.address);
      await energyTrading.connect(producer1).mintCredits(1000);
      await energyTrading.connect(producer1).transferCredits(buyer1.address, 500);
    });

    it("Should allow transferring credits", async function () {
      const transferAmount = 100n;
      
      await expect(energyTrading.connect(buyer1).transferCredits(buyer2.address, transferAmount))
        .to.emit(energyTrading, "CreditsTransferred")
        .withArgs(buyer1.address, buyer2.address, transferAmount, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      expect(await energyTrading.creditBalances(buyer1.address)).to.equal(400n);
      expect(await energyTrading.creditBalances(buyer2.address)).to.equal(100n);
    });

    it("Should reject transfer to zero address", async function () {
      await expect(
        energyTrading.connect(buyer1).transferCredits(ethers.ZeroAddress, 100)
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("Should reject transferring zero credits", async function () {
      await expect(
        energyTrading.connect(buyer1).transferCredits(buyer2.address, 0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should reject transferring more credits than balance", async function () {
      await expect(
        energyTrading.connect(buyer1).transferCredits(buyer2.address, 600)
      ).to.be.revertedWith("Insufficient credit balance");
    });
  });

  describe("Credit Redemption Functionality", function () {
    beforeEach(async function () {
      await energyTrading.connect(admin).registerProducer(producer1.address);
      await energyTrading.connect(producer1).mintCredits(1000);
      await energyTrading.connect(producer1).transferCredits(buyer1.address, 500);
    });

    it("Should allow redeeming credits", async function () {
      const redeemAmount = 200n;
      
      await expect(energyTrading.connect(buyer1).redeemCredits(redeemAmount))
        .to.emit(energyTrading, "CreditsRedeemed")
        .withArgs(buyer1.address, redeemAmount, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      expect(await energyTrading.creditBalances(buyer1.address)).to.equal(300n);
      expect(await energyTrading.totalRedeemed()).to.equal(200n);
    });

    it("Should reject redeeming zero credits", async function () {
      await expect(
        energyTrading.connect(buyer1).redeemCredits(0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should reject redeeming more credits than balance", async function () {
      await expect(
        energyTrading.connect(buyer1).redeemCredits(600)
      ).to.be.revertedWith("Insufficient credit balance");
    });
  });

  describe("Price Update Functionality", function () {
    it("Should allow admin to update price", async function () {
      const newPrice = ethers.parseEther("0.02");
      
      await expect(energyTrading.connect(admin).updatePrice(newPrice))
        .to.emit(energyTrading, "PriceUpdated")
        .withArgs(newPrice, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      expect(await energyTrading.creditPrice()).to.equal(newPrice);
    });

    it("Should reject price update by non-admin", async function () {
      const newPrice = ethers.parseEther("0.02");
      
      await expect(
        energyTrading.connect(other).updatePrice(newPrice)
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("Should reject setting zero price", async function () {
      await expect(
        energyTrading.connect(admin).updatePrice(0)
      ).to.be.revertedWith("Price must be greater than 0");
    });
  });

  describe("Market Summary Functionality", function () {
    beforeEach(async function () {
      await energyTrading.connect(admin).registerProducer(producer1.address);
      await energyTrading.connect(producer1).mintCredits(1000);
      await energyTrading.connect(producer1).transferCredits(buyer1.address, 300);
      await energyTrading.connect(buyer1).redeemCredits(100);
    });

    it("Should return correct market summary", async function () {
      const [price, totalSupply, totalRedeemed] = await energyTrading.getMarketSummary();
      
      expect(price).to.equal(ethers.parseEther("0.01"));
      expect(totalSupply).to.equal(1000n);
      expect(totalRedeemed).to.equal(100n);
    });
  });

  // Integration Tests
  describe("Complete Energy Credit Trading Process Integration Test", function () {
    it("Should complete the full energy credit trading process", async function () {
      // 1. Register producers
      await energyTrading.connect(admin).registerProducer(producer1.address);
      await energyTrading.connect(admin).registerProducer(producer2.address);

      // 2. Producers mint credits
      await energyTrading.connect(producer1).mintCredits(2000);
      await energyTrading.connect(producer2).mintCredits(1500);

      expect(await energyTrading.totalSupply()).to.equal(3500n);
      expect(await energyTrading.availableCredits()).to.equal(3500n);

      // 3. Buyers purchase credits
      const purchaseAmount1 = 500n;
      const creditPrice = await energyTrading.creditPrice();
      const purchaseCost1 = purchaseAmount1 * creditPrice;
      
      await energyTrading.connect(buyer1).buyCredits(purchaseAmount1, { value: purchaseCost1 });
      
      expect(await energyTrading.creditBalances(buyer1.address)).to.equal(500n);
      expect(await energyTrading.availableCredits()).to.equal(3000n);

      // 4. Transfer credits
      await energyTrading.connect(buyer1).transferCredits(buyer2.address, 200);
      
      expect(await energyTrading.creditBalances(buyer1.address)).to.equal(300n);
      expect(await energyTrading.creditBalances(buyer2.address)).to.equal(200n);

      // 5. Redeem credits
      await energyTrading.connect(buyer2).redeemCredits(100);
      
      expect(await energyTrading.creditBalances(buyer2.address)).to.equal(100n);
      expect(await energyTrading.totalRedeemed()).to.equal(100n);

      // 6. Update price
      const newPrice = ethers.parseEther("0.015");
      await energyTrading.connect(admin).updatePrice(newPrice);
      
      expect(await energyTrading.creditPrice()).to.equal(newPrice);

      // 7. Verify final state
      const marketSummary = await energyTrading.getMarketSummary();
      expect(marketSummary[0]).to.equal(newPrice); // price
      expect(marketSummary[1]).to.equal(3500n); // totalSupply
      expect(marketSummary[2]).to.equal(100n); // totalRedeemed
    });
  });
});