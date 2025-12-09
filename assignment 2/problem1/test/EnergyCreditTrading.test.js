const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-network-helpers");

describe("EnergyCreditTrading", function () {
  const INITIAL_PRICE = ethers.parseEther("0.001"); // 0.001 ETH per credit

  async function deployEnergyCreditFixture() {
    const [admin, producer1, producer2, buyer1, buyer2, unauthorized] = await ethers.getSigners();

    const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
    const energyMarket = await EnergyCreditTrading.deploy(INITIAL_PRICE);

    return { energyMarket, admin, producer1, producer2, buyer1, buyer2, unauthorized };
  }

  describe("Deployment", function () {
    it("Should correctly set admin and initial price", async function () {
      const { energyMarket, admin } = await loadFixture(deployEnergyCreditFixture);

      expect(await energyMarket.admin()).to.equal(admin.address);
      expect(await energyMarket.creditPrice()).to.equal(INITIAL_PRICE);
    });

    it("Should reject zero price", async function () {
      const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");

      await expect(
        EnergyCreditTrading.deploy(0)
      ).to.be.revertedWith("Initial price must be greater than zero");
    });
  });

  describe("Producer Registration", function () {
    it("Admin should be able to register producer", async function () {
      const { energyMarket, admin, producer1 } = await loadFixture(deployEnergyCreditFixture);

      await expect(energyMarket.connect(admin).registerProducer(producer1.address))
        .to.emit(energyMarket, "ProducerRegistered")
        .withArgs(producer1.address, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await energyMarket.registeredProducers(producer1.address)).to.be.true;
    });

    it("Non-admin should not be able to register producer", async function () {
      const { energyMarket, producer1, unauthorized } = await loadFixture(deployEnergyCreditFixture);

      await expect(
        energyMarket.connect(unauthorized).registerProducer(producer1.address)
      ).to.be.revertedWith("Unauthorized: Only admin can perform this action");
    });

    it("Should reject zero address", async function () {
      const { energyMarket, admin } = await loadFixture(deployEnergyCreditFixture);

      await expect(
        energyMarket.connect(admin).registerProducer(ethers.ZeroAddress)
      ).to.be.revertedWith("Invalid producer address");
    });

    it("Should reject duplicate registration", async function () {
      const { energyMarket, admin, producer1 } = await loadFixture(deployEnergyCreditFixture);

      await energyMarket.connect(admin).registerProducer(producer1.address);

      await expect(
        energyMarket.connect(admin).registerProducer(producer1.address)
      ).to.be.revertedWith("Producer already registered");
    });
  });

  describe("Credit Minting", function () {
    it("Registered producer should be able to mint credits", async function () {
      const { energyMarket, admin, producer1 } = await loadFixture(deployEnergyCreditFixture);

      await energyMarket.connect(admin).registerProducer(producer1.address);

      await expect(energyMarket.connect(producer1).mintCredits(1000))
        .to.emit(energyMarket, "CreditsMinted")
        .withArgs(producer1.address, 1000, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await energyMarket.creditBalances(producer1.address)).to.equal(1000);
      expect(await energyMarket.totalCreditsIssued()).to.equal(1000);
    });

    it("Unregistered producer should not be able to mint", async function () {
      const { energyMarket, unauthorized } = await loadFixture(deployEnergyCreditFixture);

      await expect(
        energyMarket.connect(unauthorized).mintCredits(1000)
      ).to.be.revertedWith("Unauthorized: Only registered producers can mint credits");
    });

    it("Should reject zero amount", async function () {
      const { energyMarket, admin, producer1 } = await loadFixture(deployEnergyCreditFixture);

      await energyMarket.connect(admin).registerProducer(producer1.address);

      await expect(
        energyMarket.connect(producer1).mintCredits(0)
      ).to.be.revertedWith("Amount must be greater than zero");
    });

    it("Should reject excessive mint amount", async function () {
      const { energyMarket, admin, producer1 } = await loadFixture(deployEnergyCreditFixture);

      await energyMarket.connect(admin).registerProducer(producer1.address);

      await expect(
        energyMarket.connect(producer1).mintCredits(1000001)
      ).to.be.revertedWith("Mint amount too large");
    });
  });

  describe("Buying Credits", function () {
    it("User should be able to buy credits from producer", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      const amount = 100;
      const cost = INITIAL_PRICE * BigInt(amount);

      await expect(
        energyMarket.connect(buyer1).buyCredits(producer1.address, amount, { value: cost })
      ).to.emit(energyMarket, "CreditsPurchased")
        .withArgs(buyer1.address, producer1.address, amount, cost, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await energyMarket.creditBalances(buyer1.address)).to.equal(amount);
      expect(await energyMarket.creditBalances(producer1.address)).to.equal(900); // 1000 - 100
      expect(await energyMarket.totalCreditsSold()).to.equal(amount);
    });

    it("Should reject insufficient Ether", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      const amount = 100;
      const insufficientPayment = INITIAL_PRICE * BigInt(amount) / BigInt(2);

      await expect(
        energyMarket.connect(buyer1).buyCredits(producer1.address, amount, { value: insufficientPayment })
      ).to.be.revertedWith("Insufficient Ether sent");
    });

    it("Should refund excess Ether", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      const amount = 100;
      const exactCost = INITIAL_PRICE * BigInt(amount);
      const overpayment = exactCost + ethers.parseEther("0.01");

      const balanceBefore = await ethers.provider.getBalance(buyer1.address);

      const tx = await energyMarket.connect(buyer1).buyCredits(producer1.address, amount, { value: overpayment });
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      const balanceAfter = await ethers.provider.getBalance(buyer1.address);

      // Should only spend exact amount + gas
      expect(balanceBefore - balanceAfter).to.be.closeTo(exactCost + gasUsed, ethers.parseEther("0.0001"));
    });

    it("Should reject zero amount", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      await expect(
        energyMarket.connect(buyer1).buyCredits(producer1.address, 0, { value: INITIAL_PRICE })
      ).to.be.revertedWith("Amount must be greater than zero");
    });

    it("Should reject buying from unregistered producer", async function () {
      const { energyMarket, buyer1, unauthorized } = await loadFixture(deployEnergyCreditFixture);

      await expect(
        energyMarket.connect(buyer1).buyCredits(unauthorized.address, 100, { value: INITIAL_PRICE * BigInt(100) })
      ).to.be.revertedWith("Seller must be a registered producer");
    });

    it("Should reject when producer has insufficient credits", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint few credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(50);

      await expect(
        energyMarket.connect(buyer1).buyCredits(producer1.address, 100, { value: INITIAL_PRICE * BigInt(100) })
      ).to.be.revertedWith("Seller has insufficient credits");
    });

    it("Producer should receive payment", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      const amount = 100;
      const cost = INITIAL_PRICE * BigInt(amount);

      const producerBalanceBefore = await ethers.provider.getBalance(producer1.address);

      await energyMarket.connect(buyer1).buyCredits(producer1.address, amount, { value: cost });

      const producerBalanceAfter = await ethers.provider.getBalance(producer1.address);

      // Producer should receive payment
      expect(producerBalanceAfter - producerBalanceBefore).to.equal(cost);
    });
  });

  describe("Transferring Credits", function () {
    it("Should be able to transfer credits", async function () {
      const { energyMarket, admin, producer1, buyer1, buyer2 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      // Purchase some credits first
      await energyMarket.connect(buyer1).buyCredits(producer1.address, 100, { value: INITIAL_PRICE * BigInt(100) });

      await expect(energyMarket.connect(buyer1).transferCredits(buyer2.address, 30))
        .to.emit(energyMarket, "CreditsTransferred")
        .withArgs(buyer1.address, buyer2.address, 30, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await energyMarket.creditBalances(buyer1.address)).to.equal(70);
      expect(await energyMarket.creditBalances(buyer2.address)).to.equal(30);
    });

    it("Should reject insufficient balance", async function () {
      const { energyMarket, admin, producer1, buyer1, buyer2 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      await energyMarket.connect(buyer1).buyCredits(producer1.address, 50, { value: INITIAL_PRICE * BigInt(50) });

      await expect(
        energyMarket.connect(buyer1).transferCredits(buyer2.address, 100)
      ).to.be.revertedWith("Insufficient credit balance");
    });

    it("Should reject zero address", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      await energyMarket.connect(buyer1).buyCredits(producer1.address, 50, { value: INITIAL_PRICE * BigInt(50) });

      await expect(
        energyMarket.connect(buyer1).transferCredits(ethers.ZeroAddress, 10)
      ).to.be.revertedWith("Invalid recipient address");
    });
  });

  describe("Redeeming Credits", function () {
    it("Should be able to redeem (burn) credits", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      await energyMarket.connect(buyer1).buyCredits(producer1.address, 100, { value: INITIAL_PRICE * BigInt(100) });

      await expect(energyMarket.connect(buyer1).redeemCredits(40))
        .to.emit(energyMarket, "CreditsRedeemed")
        .withArgs(buyer1.address, 40, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await energyMarket.creditBalances(buyer1.address)).to.equal(60);
      expect(await energyMarket.totalCreditsRedeemed()).to.equal(40);
    });

    it("Should reject insufficient balance", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      await energyMarket.connect(buyer1).buyCredits(producer1.address, 30, { value: INITIAL_PRICE * BigInt(30) });

      await expect(
        energyMarket.connect(buyer1).redeemCredits(50)
      ).to.be.revertedWith("Insufficient credit balance");
    });
  });

  describe("Market Summary", function () {
    it("Should return correct market statistics", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register and mint
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      // Purchase
      await energyMarket.connect(buyer1).buyCredits(producer1.address, 200, { value: INITIAL_PRICE * BigInt(200) });

      // Redeem
      await energyMarket.connect(buyer1).redeemCredits(50);

      const [price, totalSupply, totalRedeemed] = await energyMarket.getMarketSummary();

      expect(price).to.equal(INITIAL_PRICE);
      expect(totalSupply).to.equal(950); // 1000 issued - 50 redeemed (P2P 模式下不包含 sold)
      expect(totalRedeemed).to.equal(50);
    });
  });

  describe("Price Update (Bonus Feature)", function () {
    it("Admin should be able to update price", async function () {
      const { energyMarket, admin } = await loadFixture(deployEnergyCreditFixture);

      const newPrice = ethers.parseEther("0.002");

      await expect(energyMarket.connect(admin).updatePrice(newPrice))
        .to.emit(energyMarket, "PriceUpdated")
        .withArgs(INITIAL_PRICE, newPrice, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await energyMarket.creditPrice()).to.equal(newPrice);
    });

    it("Non-admin should not be able to update price", async function () {
      const { energyMarket, unauthorized } = await loadFixture(deployEnergyCreditFixture);

      await expect(
        energyMarket.connect(unauthorized).updatePrice(ethers.parseEther("0.002"))
      ).to.be.revertedWith("Unauthorized: Only admin can perform this action");
    });
  });

  describe("Fund Withdrawal", function () {
    it("In P2P mode, contract usually has no balance (funds go directly to producer)", async function () {
      const { energyMarket, admin, producer1, buyer1 } = await loadFixture(deployEnergyCreditFixture);

      // Register producer and mint credits first
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(producer1).mintCredits(1000);

      // Purchase some credits (funds go directly to producer)
      const amount = 100;
      const cost = INITIAL_PRICE * BigInt(amount);
      await energyMarket.connect(buyer1).buyCredits(producer1.address, amount, { value: cost });

      // Contract balance should be 0 (money goes to producer)
      expect(await energyMarket.getContractBalance()).to.equal(0);
    });

    it("Should reject withdrawal when balance is zero", async function () {
      const { energyMarket, admin } = await loadFixture(deployEnergyCreditFixture);

      await expect(
        energyMarket.connect(admin).withdrawFunds()
      ).to.be.revertedWith("No funds available for withdrawal");
    });
  });

  describe("Integration Test: Complete Market Flow", function () {
    it("Should support complete energy credit lifecycle", async function () {
      const { energyMarket, admin, producer1, producer2, buyer1, buyer2 } = await loadFixture(deployEnergyCreditFixture);

      // 1. Register producers
      await energyMarket.connect(admin).registerProducer(producer1.address);
      await energyMarket.connect(admin).registerProducer(producer2.address);

      // 2. Producers mint credits
      await energyMarket.connect(producer1).mintCredits(5000);
      await energyMarket.connect(producer2).mintCredits(3000);

      // 3. Buyers purchase credits from producers
      await energyMarket.connect(buyer1).buyCredits(producer1.address, 1000, { value: INITIAL_PRICE * BigInt(1000) });
      await energyMarket.connect(buyer2).buyCredits(producer2.address, 500, { value: INITIAL_PRICE * BigInt(500) });

      // 4. Transfer between buyers
      await energyMarket.connect(buyer1).transferCredits(buyer2.address, 200);

      // 5. Redeem credits
      await energyMarket.connect(buyer1).redeemCredits(300);
      await energyMarket.connect(buyer2).redeemCredits(100);

      // Verify final state
      expect(await energyMarket.creditBalances(buyer1.address)).to.equal(500); // 1000 - 200 - 300
      expect(await energyMarket.creditBalances(buyer2.address)).to.equal(600); // 500 + 200 - 100
      expect(await energyMarket.totalCreditsIssued()).to.equal(8000);
      expect(await energyMarket.totalCreditsSold()).to.equal(1500);
      expect(await energyMarket.totalCreditsRedeemed()).to.equal(400);
    });
  });
});
