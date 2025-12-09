const { expect } = require("chai");
const { ethers } = require("hardhat");

// Energy Credit Trading Contract Tests
describe("EnergyCreditTrading", function () {
  let energyCreditTrading;
  let admin, producer1, producer2, buyer1, buyer2, unauthorized;
  const INITIAL_PRICE = ethers.parseEther("0.01"); // 0.01 ETH per credit

  beforeEach(async function () {
    // Get test accounts
    [admin, producer1, producer2, buyer1, buyer2, unauthorized] = await ethers.getSigners();

    // Deploy contract
    const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
    energyCreditTrading = await EnergyCreditTrading.deploy(INITIAL_PRICE);
    // console.log("Contract deployed at:", await energyCreditTrading.getAddress());
  });

  describe("Constructor", function () {
    it("should initialize with valid price", async function () {
      expect(await energyCreditTrading.admin()).to.equal(admin.address);
      expect(await energyCreditTrading.creditPrice()).to.equal(INITIAL_PRICE);
      expect(await energyCreditTrading.totalSupply()).to.equal(0);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(0);
      expect(await energyCreditTrading.totalSold()).to.equal(0);
    });

    it("should reject zero price", async function () {
      const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
      await expect(
        EnergyCreditTrading.deploy(0)
      ).to.be.revertedWith("Price must be greater than 0");
    });
  });

  describe("registerProducer", function () {
    it("should allow admin to register producer", async function () {
      // Test admin registering a producer
      await expect(
        energyCreditTrading.connect(admin).registerProducer(producer1.address)
      )
        .to.emit(energyCreditTrading, "ProducerRegistered")
        .withArgs(producer1.address);

      // Verify registration status
      expect(await energyCreditTrading.registeredProducers(producer1.address)).to.be.true;
    });

    it("should reject non-admin calls", async function () {
      await expect(
        energyCreditTrading.connect(unauthorized).registerProducer(producer1.address)
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("should reject duplicate registration", async function () {
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      
      await expect(
        energyCreditTrading.connect(admin).registerProducer(producer1.address)
      ).to.be.revertedWith("Producer already registered");
    });

    it("should reject zero address", async function () {
      await expect(
        energyCreditTrading.connect(admin).registerProducer(ethers.ZeroAddress)
      ).to.be.revertedWith("Invalid producer address");
    });
  });

  describe("mintCredits", function () {
    beforeEach(async function () {
      // Register producer1
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
    });

    it("should allow registered producer to mint credits", async function () {
      const amount = 100;
      
      await expect(
        energyCreditTrading.connect(producer1).mintCredits(amount)
      )
        .to.emit(energyCreditTrading, "CreditsMinted")
        .withArgs(producer1.address, amount);

      expect(await energyCreditTrading.creditBalances(producer1.address)).to.equal(amount);
      expect(await energyCreditTrading.totalSupply()).to.equal(amount);
    });

    it("should reject non-producer calls", async function () {
      await expect(
        energyCreditTrading.connect(unauthorized).mintCredits(100)
      ).to.be.revertedWith("Only registered producers can mint credits");
    });

    it("should reject zero amount", async function () {
      await expect(
        energyCreditTrading.connect(producer1).mintCredits(0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("should accumulate minted credits", async function () {
      await energyCreditTrading.connect(producer1).mintCredits(100);
      await energyCreditTrading.connect(producer1).mintCredits(50);
      
      expect(await energyCreditTrading.creditBalances(producer1.address)).to.equal(150);
      expect(await energyCreditTrading.totalSupply()).to.equal(150);
    });
  });

  describe("buyCredits", function () {
    beforeEach(async function () {
      // Setup: register producer, mint credits, list them for sale
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      await energyCreditTrading.connect(producer1).mintCredits(1000);
      await energyCreditTrading.connect(producer1).listCreditsForSale(1000);
    });

    it("should allow buying credits with exact payment", async function () {
      const amount = 10;
      const totalCost = INITIAL_PRICE * BigInt(amount);

      await expect(
        energyCreditTrading.connect(buyer1).buyCredits(amount, { value: totalCost })
      )
        .to.emit(energyCreditTrading, "CreditsPurchased")
        .withArgs(buyer1.address, amount, totalCost);

      expect(await energyCreditTrading.creditBalances(buyer1.address)).to.equal(amount);
      expect(await energyCreditTrading.totalSold()).to.equal(amount);
      expect(await energyCreditTrading.marketplacePool()).to.equal(990);
    });

    it("should handle excess payment with refund", async function () {
      const amount = 10;
      const totalCost = INITIAL_PRICE * BigInt(amount);
      const excessPayment = totalCost + ethers.parseEther("0.05");

      const initialBalance = await ethers.provider.getBalance(buyer1.address);

      const tx = await energyCreditTrading.connect(buyer1).buyCredits(amount, { value: excessPayment });
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      const finalBalance = await ethers.provider.getBalance(buyer1.address);

      // Buyer should have paid only totalCost + gas
      expect(initialBalance - finalBalance).to.be.closeTo(totalCost + gasUsed, ethers.parseEther("0.0001"));
      expect(await energyCreditTrading.creditBalances(buyer1.address)).to.equal(amount);
    });

    it("should reject insufficient payment", async function () {
      const amount = 10;
      const totalCost = INITIAL_PRICE * BigInt(amount);
      const insufficientPayment = totalCost - ethers.parseEther("0.001");

      await expect(
        energyCreditTrading.connect(buyer1).buyCredits(amount, { value: insufficientPayment })
      ).to.be.revertedWith("Insufficient Ether sent");
    });

    it("should reject purchase exceeding marketplace supply", async function () {
      const amount = 1500; // More than the 1000 available
      const totalCost = INITIAL_PRICE * BigInt(amount);

      await expect(
        energyCreditTrading.connect(buyer1).buyCredits(amount, { value: totalCost })
      ).to.be.revertedWith("Insufficient credits available in marketplace");
    });

    it("should reject zero amount", async function () {
      await expect(
        energyCreditTrading.connect(buyer1).buyCredits(0, { value: INITIAL_PRICE })
      ).to.be.revertedWith("Amount must be greater than 0");
    });
  });

  describe("transferCredits", function () {
    beforeEach(async function () {
      // Register producer, mint, list, and buy some credits for buyer1
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      await energyCreditTrading.connect(producer1).mintCredits(1000);
      await energyCreditTrading.connect(producer1).listCreditsForSale(1000);
      
      const amount = 100;
      const totalCost = INITIAL_PRICE * BigInt(amount);
      await energyCreditTrading.connect(buyer1).buyCredits(amount, { value: totalCost });
    });

    it("should transfer credits between accounts", async function () {
      const transferAmount = 30;

      await expect(
        energyCreditTrading.connect(buyer1).transferCredits(buyer2.address, transferAmount)
      )
        .to.emit(energyCreditTrading, "CreditsTransferred")
        .withArgs(buyer1.address, buyer2.address, transferAmount);

      expect(await energyCreditTrading.creditBalances(buyer1.address)).to.equal(70);
      expect(await energyCreditTrading.creditBalances(buyer2.address)).to.equal(30);
    });

    it("should reject insufficient balance", async function () {
      await expect(
        energyCreditTrading.connect(buyer1).transferCredits(buyer2.address, 101)
      ).to.be.revertedWith("Insufficient credit balance");
    });

    it("should reject zero address", async function () {
      await expect(
        energyCreditTrading.connect(buyer1).transferCredits(ethers.ZeroAddress, 10)
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("should reject zero amount", async function () {
      await expect(
        energyCreditTrading.connect(buyer1).transferCredits(buyer2.address, 0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });
  });

  describe("redeemCredits", function () {
    beforeEach(async function () {
      // Register producer and mint credits, then buy some
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      await energyCreditTrading.connect(producer1).mintCredits(100);
      
      // Transfer some to buyer1
      await energyCreditTrading.connect(producer1).transferCredits(buyer1.address, 100);
    });

    it("should burn credits correctly", async function () {
      const redeemAmount = 40;
      const initialSupply = await energyCreditTrading.totalSupply();

      await expect(
        energyCreditTrading.connect(buyer1).redeemCredits(redeemAmount)
      )
        .to.emit(energyCreditTrading, "CreditsRedeemed")
        .withArgs(buyer1.address, redeemAmount);

      expect(await energyCreditTrading.creditBalances(buyer1.address)).to.equal(60);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(redeemAmount);
      expect(await energyCreditTrading.totalSupply()).to.equal(initialSupply - BigInt(redeemAmount));
    });

    it("should reject insufficient balance", async function () {
      await expect(
        energyCreditTrading.connect(buyer1).redeemCredits(101)
      ).to.be.revertedWith("Insufficient credit balance");
    });

    it("should reject zero amount", async function () {
      await expect(
        energyCreditTrading.connect(buyer1).redeemCredits(0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });
  });

  describe("updatePrice", function () {
    it("should allow admin to update price", async function () {
      const newPrice = ethers.parseEther("0.02");

      await expect(
        energyCreditTrading.connect(admin).updatePrice(newPrice)
      )
        .to.emit(energyCreditTrading, "PriceUpdated")
        .withArgs(newPrice);

      expect(await energyCreditTrading.creditPrice()).to.equal(newPrice);
    });

    it("should reject non-admin calls", async function () {
      const newPrice = ethers.parseEther("0.02");

      await expect(
        energyCreditTrading.connect(unauthorized).updatePrice(newPrice)
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("should reject zero price", async function () {
      await expect(
        energyCreditTrading.connect(admin).updatePrice(0)
      ).to.be.revertedWith("Price must be greater than 0");
    });
  });

  describe("getMarketSummary", function () {
    it("should return correct metrics", async function () {
      // Register producer and mint credits
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      await energyCreditTrading.connect(producer1).mintCredits(200);

      // Transfer some to buyer1 and have them redeem
      await energyCreditTrading.connect(producer1).transferCredits(buyer1.address, 50);
      await energyCreditTrading.connect(buyer1).redeemCredits(20);

      const [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();

      expect(price).to.equal(INITIAL_PRICE);
      expect(supply).to.equal(180); // 200 minted - 20 redeemed
      expect(redeemed).to.equal(20);
    });

    it("should return initial state correctly", async function () {
      const [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();

      expect(price).to.equal(INITIAL_PRICE);
      expect(supply).to.equal(0);
      expect(redeemed).to.equal(0);
    });
  });
});
