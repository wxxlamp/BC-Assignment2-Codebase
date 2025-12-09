const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EnergyCreditPlatform", function () {
  let EnergyCreditPlatform;
  let platform;
  let owner, producer, consumer;

  beforeEach(async function () {
    [owner, producer, consumer] = await ethers.getSigners();
    EnergyCreditPlatform = await ethers.getContractFactory("EnergyCreditPlatform");
    platform = await EnergyCreditPlatform.deploy(ethers.parseEther("0.01"));  //ethers.parseEther
  });

  // Unit Tests
  describe("Deployment", function () {
    it("Should set initial price and owner", async function () {
      expect(await platform.price()).to.equal(ethers.parseEther("0.01"));
      expect(await platform.owner()).to.equal(owner.address);
    });

    it("Should revert if initial price is zero", async function () {
      await expect(EnergyCreditPlatform.deploy(0))
        .to.be.revertedWith("Initial price must be greater than 0");
    });
  });

  describe("registerProducer", function () {
    it("Should allow owner to register producer", async function () {
      await platform.registerProducer(producer.address);
      expect(await platform.isProducer(producer.address)).to.be.true;
    });

    it("Should revert if not owner", async function () {
      await expect(platform.connect(producer).registerProducer(producer.address))
        .to.be.revertedWithCustomError(platform, "OwnableUnauthorizedAccount");
    });
  });

  describe("mintCredits", function () {
    beforeEach(async function () {
      await platform.registerProducer(producer.address);
    });

    it("Should allow producer to mint credits", async function () {
      await platform.connect(producer).mintCredits(100);
      expect(await platform.balanceOf(producer.address)).to.equal(100);
    });

    it("Should revert if not producer", async function () {
      await expect(platform.connect(consumer).mintCredits(100))
        .to.be.revertedWith("Not a registered producer");
    });
  });

  describe("buyCredits", function () {
    it("Should allow buying credits with correct ETH", async function () {
      const amount = 5;
      const cost = ethers.parseEther("0.05");  // ethers.parseEther
      await platform.connect(consumer).buyCredits(amount, { value: cost });
      expect(await platform.balanceOf(consumer.address)).to.equal(5);
    });

    it("Should revert with incorrect ETH", async function () {
      await expect(platform.connect(consumer).buyCredits(5, { value: ethers.parseEther("0.04") }))
        .to.be.revertedWith("Incorrect Ether amount sent");
    });
  });

  describe("redeemCredits", function () {
    beforeEach(async function () {
      await platform.registerProducer(producer.address);
      await platform.connect(producer).mintCredits(100);
      await platform.connect(producer).transfer(consumer.address, 50);
    });

    it("Should redeem and burn credits", async function () {
      await platform.connect(consumer).redeemCredits(20);
      expect(await platform.balanceOf(consumer.address)).to.equal(30);
      expect(await platform.totalRedeemed()).to.equal(20);
    });

    it("Should revert if insufficient balance", async function () {
      await expect(platform.connect(consumer).redeemCredits(60))
        .to.be.revertedWith("Insufficient balance");
    });
  });

  // Integration Tests
    describe("Full market flow", function () {
    it("Should handle registration, mint, buy, transfer, redeem", async function () {
      await platform.registerProducer(producer.address);
      await platform.connect(producer).mintCredits(100);
      await platform.connect(producer).transfer(consumer.address, 50);

      const cost = ethers.parseEther("0.02");
      await platform.connect(consumer).buyCredits(2, { value: cost });
      expect(await platform.balanceOf(consumer.address)).to.equal(52);

      await platform.connect(consumer).redeemCredits(10);
      const summary = await platform.getMarketSummary();
      expect(summary[1]).to.equal(92);
      expect(summary[2]).to.equal(10);   // redeemed
    });

    it("Should emit events on key actions", async function () {
      await platform.registerProducer(producer.address);
      await expect(platform.connect(producer).mintCredits(100))
        .to.emit(platform, "CreditsMinted")
        .withArgs(producer.address, 100);
    });
  });
});