const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DecentralizedEnergyCredit", function () {
  it("Should deploy and initialize correctly", async function () {
    const [owner] = await ethers.getSigners();

    const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
    const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
    await credit.waitForDeployment(); // ✅ v6

    expect(await credit.name()).to.equal("Energy Credit");
    expect(await credit.symbol()).to.equal("ECRED");
    expect(await credit.owner()).to.equal(owner.address);
    expect(await credit.creditPrice()).to.equal(0n);
    expect(await credit.totalRedeemed()).to.equal(0n);
  });

  describe("Producer Registration", function () {
    it("Should allow owner to register a producer", async function () {
      const [owner, producer] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await credit.registerProducer(producer.address);
      expect(await credit.registeredProducers(producer.address)).to.be.true;

      await expect(credit.connect(producer).registerProducer(owner.address))
        .to.be.revertedWith("Ownable: caller is not the owner");
    });

    it("Should not allow duplicate registration", async function () {
      const [owner, producer] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await credit.registerProducer(producer.address);
      await expect(credit.registerProducer(producer.address))
        .to.be.revertedWith("Producer already registered");
    });
  });

  describe("Minting Credits", function () {
    it("Should allow registered producer to mint credits", async function () {
      const [owner, producer] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await credit.registerProducer(producer.address);
      await credit.connect(producer).mintCredits(100);
      expect(await credit.balanceOf(producer.address)).to.equal(100n);
    });

    it("Should not allow unregistered producer to mint", async function () {
      const [owner, addr1] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await expect(credit.connect(addr1).mintCredits(100))
        .to.be.revertedWith("Only registered producers can mint");
    });

    it("Should not allow minting zero amount", async function () {
      const [owner, producer] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await credit.registerProducer(producer.address);
      await expect(credit.connect(producer).mintCredits(0))
        .to.be.revertedWith("Amount must be positive");
    });
  });

  describe("Buying Credits", function () {
    it("Should allow users to buy credits with ETH", async function () {
      const [owner, buyer] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      const price = ethers.parseEther("0.01");
      await credit.setCreditPrice(price);

      const amount = 50;
      const totalCost = price * BigInt(amount);

      await credit.connect(buyer).buyCredits(amount, { value: totalCost });

      expect(await credit.balanceOf(buyer.address)).to.equal(BigInt(amount));
      expect(await ethers.provider.getBalance(credit.getAddress())).to.equal(totalCost);
    });

    it("Should revert if insufficient ETH sent", async function () {
      const [owner, buyer] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await credit.setCreditPrice(ethers.parseEther("0.01"));
      await expect(
        credit.connect(buyer).buyCredits(10, { value: ethers.parseEther("0.05") })
      ).to.be.revertedWith("Insufficient ETH sent");
    });

    it("Should revert if credit price is not set", async function () {
      const [owner, buyer] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await expect(
        credit.connect(buyer).buyCredits(10, { value: ethers.parseEther("1") })
      ).to.be.revertedWith("Credit price not set");
    });
  });

  describe("Redeeming Credits", function () {
    it("Should allow user to redeem credits", async function () {
      const [owner, user] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await credit.registerProducer(owner.address);
      await credit.mintCredits(200);
      await credit.transfer(user.address, 100);
      await credit.connect(user).redeemCredits(30);

      expect(await credit.balanceOf(user.address)).to.equal(70n);
      expect(await credit.totalRedeemed()).to.equal(30n);
    });

    it("Should not allow redeeming more than balance", async function () {
      const [owner, user] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await credit.registerProducer(owner.address);
      await credit.mintCredits(50);
      await credit.transfer(user.address, 20);

      await expect(credit.connect(user).redeemCredits(30))
        .to.be.revertedWith("Insufficient credits");
    });
  });

  describe("Market Summary and Price Setting", function () {
    it("Should return correct market summary", async function () {
      const [owner] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      const price = ethers.parseEther("0.02");
      await credit.setCreditPrice(price);
      await credit.registerProducer(owner.address);
      await credit.mintCredits(1000);

      const [p, supply, redeemed] = await credit.getMarketSummary();
      expect(p).to.equal(price);
      expect(supply).to.equal(1000n);
      expect(redeemed).to.equal(0n);
    });

    it("Should allow owner to set credit price", async function () {
      const [owner] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      const newPrice = ethers.parseEther("0.05");
      await credit.setCreditPrice(newPrice);
      expect(await credit.creditPrice()).to.equal(newPrice);
    });

    it("Should not allow non-owner to set price", async function () {
      const [owner, addr1] = await ethers.getSigners();
      const Credit = await ethers.getContractFactory("DecentralizedEnergyCredit");
      const credit = await Credit.deploy("Energy Credit", "ECRED", owner.address);
      await credit.waitForDeployment();

      await expect(credit.connect(addr1).setCreditPrice(100))
        .to.be.revertedWith("Ownable: caller is not the owner");
    });
  });
});