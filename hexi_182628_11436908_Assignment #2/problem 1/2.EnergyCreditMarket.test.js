const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EnergyCreditMarket", function () {
  let energyCreditMarket;
  let admin, producer, buyer, recipient;
  const INITIAL_PRICE = ethers.parseEther("0.01");
  const TOKENS_TO_MINT = 100;
  const TOKENS_TO_BUY = 50;

  beforeEach(async function () {
    [admin, producer, buyer, recipient] = await ethers.getSigners();

    const EnergyCreditMarket = await ethers.getContractFactory("EnergyCreditMarket");
    energyCreditMarket = await EnergyCreditMarket.deploy(INITIAL_PRICE);
    await energyCreditMarket.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should deploy with correct admin and price", async function () {
      expect(await energyCreditMarket.admin()).to.equal(admin.address);
      expect(await energyCreditMarket.pricePerCredit()).to.equal(INITIAL_PRICE);
    });

    it("Should reject deployment with zero price", async function () {
      const EnergyCreditMarket = await ethers.getContractFactory("EnergyCreditMarket");
      await expect(EnergyCreditMarket.deploy(0)).to.be.revertedWith("price = 0");
    });
  });

  describe("Producer Registration", function () {
    it("Should allow admin to register producers", async function () {
      await expect(energyCreditMarket.connect(admin).registerProducer(producer.address))
        .to.emit(energyCreditMarket, "ProducerRegistered")
        .withArgs(producer.address);
    });

    it("Should reject registration by non-admin", async function () {
      await expect(
        energyCreditMarket.connect(buyer).registerProducer(producer.address)
      ).to.be.revertedWith("not admin");
    });
  });

  describe("Credit Minting", function () {
    beforeEach(async function () {
      await energyCreditMarket.connect(admin).registerProducer(producer.address);
    });

    it("Should allow registered producers to mint credits", async function () {
      await expect(energyCreditMarket.connect(producer).mintCredits(TOKENS_TO_MINT))
        .to.emit(energyCreditMarket, "CreditsMinted")
        .withArgs(producer.address, TOKENS_TO_MINT);

      expect(await energyCreditMarket.balanceOf(producer.address)).to.equal(TOKENS_TO_MINT);
    });

    it("Should reject minting by non-producers", async function () {
      await expect(
        energyCreditMarket.connect(buyer).mintCredits(TOKENS_TO_MINT)
      ).to.be.revertedWith("not producer");
    });
  });

  describe("Credit Purchasing", function () {
    beforeEach(async function () {
      await energyCreditMarket.connect(admin).registerProducer(producer.address);
      await energyCreditMarket.connect(producer).mintCredits(TOKENS_TO_MINT);
    });

    it("Should allow buying credits with correct payment", async function () {
      const cost = INITIAL_PRICE * BigInt(TOKENS_TO_BUY);

      await expect(
        energyCreditMarket.connect(buyer).buyCredits(TOKENS_TO_BUY, { value: cost })
      ).to.emit(energyCreditMarket, "CreditsPurchased")
      .withArgs(buyer.address, TOKENS_TO_BUY, cost);

      expect(await energyCreditMarket.balanceOf(buyer.address)).to.equal(TOKENS_TO_BUY);
    });

    it("Should reject buying with incorrect payment", async function () {
      const wrongAmount = INITIAL_PRICE * BigInt(TOKENS_TO_BUY - 1);

      await expect(
        energyCreditMarket.connect(buyer).buyCredits(TOKENS_TO_BUY, { value: wrongAmount })
      ).to.be.revertedWith("incorrect payment");
    });
  });

  describe("Credit Transfer", function () {
    beforeEach(async function () {
      await energyCreditMarket.connect(admin).registerProducer(producer.address);
      await energyCreditMarket.connect(producer).mintCredits(TOKENS_TO_MINT);
    });

    it("Should allow transferring credits between accounts", async function () {
      await expect(energyCreditMarket.connect(producer).transferCredits(buyer.address, TOKENS_TO_BUY))
        .to.emit(energyCreditMarket, "CreditsTransferred")
        .withArgs(producer.address, buyer.address, TOKENS_TO_BUY);

      expect(await energyCreditMarket.balanceOf(producer.address)).to.equal(TOKENS_TO_MINT - TOKENS_TO_BUY);
      expect(await energyCreditMarket.balanceOf(buyer.address)).to.equal(TOKENS_TO_BUY);
    });

    it("Should reject transfer exceeding balance", async function () {
      await expect(
        energyCreditMarket.connect(producer).transferCredits(buyer.address, TOKENS_TO_MINT + 1)
      ).to.be.revertedWith("insufficient credits");
    });
  });

  describe("Withdrawal", function () {
    beforeEach(async function () {
      await energyCreditMarket.connect(admin).registerProducer(producer.address);
      await energyCreditMarket.connect(producer).mintCredits(TOKENS_TO_MINT);

      const cost = INITIAL_PRICE * BigInt(TOKENS_TO_BUY);
      await energyCreditMarket.connect(buyer).buyCredits(TOKENS_TO_BUY, { value: cost });
    });

    it("Should allow admin to withdraw funds", async function () {
      const contractBalance = await ethers.provider.getBalance(energyCreditMarket.target);
      const withdrawAmount = contractBalance / 2n;

      await expect(energyCreditMarket.connect(admin).withdraw(recipient.address, withdrawAmount))
        .to.not.be.reverted;
    });

    it("Should reject withdrawal by non-admin", async function () {
      const contractBalance = await ethers.provider.getBalance(energyCreditMarket.target);

      await expect(
        energyCreditMarket.connect(buyer).withdraw(recipient.address, contractBalance)
      ).to.be.revertedWith("not admin");
    });
  });
});