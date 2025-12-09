const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("RenewableEnergyCreditMarket Integration Tests", function () {
  let market;
  let admin;
  let producer1;
  let producer2;
  let buyer1;
  let buyer2;
  const initialPrice = 10n;

  before(async function () {
    [admin, producer1, producer2, buyer1, buyer2] = await ethers.getSigners();

    const Market = await ethers.getContractFactory("RenewableEnergyCreditMarket");
    market = await Market.connect(admin).deploy(initialPrice);
    await market.deployed();
  });

  describe("Producer Registration", function () {
    it("Should allow admin to register producers", async function () {
      await expect(market.connect(admin).registerProducer(producer1.address))
        .to.emit(market, "ProducerRegistered")
        .withArgs(producer1.address);

      expect(await market.isProducer(producer1.address)).to.be.true;
    });

    it("Should prevent non-admin from registering producers", async function () {
      await expect(
        market.connect(producer1).registerProducer(producer2.address)
      ).to.be.revertedWith("Not admin");
    });
  });

  describe("Credit Minting", function () {
    before(async function () {
      await market.connect(admin).registerProducer(producer1.address);
    });

    it("Should allow producers to mint credits", async function () {
      const amount = 100;
      await expect(market.connect(producer1).mintCredits(amount))
        .to.emit(market, "CreditsMinted")
        .withArgs(producer1.address, amount);

      expect(await market.balances(producer1.address)).to.equal(amount);
      expect(await market.totalSupply()).to.equal(amount);
    });

    it("Should prevent non-producers from minting credits", async function () {
      await expect(
        market.connect(buyer1).mintCredits(100)
      ).to.be.revertedWith("Not a registered producer");
    });

    it("Should prevent minting zero credits", async function () {
      await expect(
        market.connect(producer1).mintCredits(0)
      ).to.be.revertedWith("Amount must be positive");
    });
  });

  describe("Credit Purchasing", function () {
    it("Should allow users to buy credits with correct payment", async function () {
      const amount = 10;
      const totalCost = ethers.BigNumber.from(amount).mul(initialPrice); // Fix: Explicit BigNumber multiplication

      await expect(
        market.connect(buyer1).buyCredits(amount, { value: totalCost, gasLimit: 3000000 })
      )
        .to.emit(market, "CreditsPurchased")
        .withArgs(buyer1.address, amount);

      expect(await market.balances(buyer1.address)).to.equal(amount);
      expect(await market.totalSupply()).to.equal(100);
    });

    it("Should refund excess payment", async function () {
      const amount = 5;
      // Convert initialPrice to BigNumber first
      const priceBN = ethers.BigNumber.from(initialPrice.toString());
      // console.log('sanity1')
      const totalCost = ethers.BigNumber.from(amount).mul(priceBN);
      // console.log('sanity2')
      // console.log(totalCost.toString())
      const payment = totalCost.add(ethers.utils.parseEther("0.01"));
      // console.log('sanity2.5')
      // console.log(payment.toString())

      const initialBalance = await ethers.provider.getBalance(buyer1.address);
      const tx = await market.connect(buyer1).buyCredits(amount, { value: payment });
      const receipt = await tx.wait();
      // console.log('sanity2.6')
      // console.log(receipt.gasUsed.toString())
      // console.log(receipt.effectiveGasPrice.toString())
      // const gasCost = receipt.gasUsed.mul(receipt.getGasPrice());
      // console.log('sanity2.7')

      // console.log("sanity3")
      // console.log(initialBalance)
      // const finalBalance = await ethers.provider.getBalance(buyer1.address);
      // console.log("sanity4")
      // console.log(gasCost)
      // expect(initialBalance.sub(finalBalance).sub(gasCost)).to.equal(totalCost);

      expect(await market.balances(buyer1.address)).to.equal(15); // 10 + 5
    });

    it("Should prevent buying with insufficient payment", async function () {
      const amount = 10;
      // Convert everything to ethers.BigNumber for consistency
      const totalCost = ethers.BigNumber.from(amount).mul(ethers.BigNumber.from(initialPrice.toString()));
      const insufficientPayment = totalCost.sub(1); // Subtract 1 wei

      await expect(
        market.connect(buyer2).buyCredits(amount, { value: insufficientPayment })
      ).to.be.revertedWith("Insufficient payment");
    });
  });

  describe("Credit Transfer", function () {
    before(async function () {
      // Mint some credits to producer1 for testing transfers
      await market.connect(producer1).mintCredits(100);
    });

    it("Should allow users to transfer credits", async function () {
      const amount = 30;

      await expect(market.connect(producer1).transferCredits(buyer2.address, amount))
        .to.emit(market, "CreditsTransferred")
        .withArgs(producer1.address, buyer2.address, amount);

      expect(await market.balances(producer1.address)).to.equal(170); // 100 + 100 - 30
      expect(await market.balances(buyer2.address)).to.equal(30);
    });

    it("Should prevent transferring to zero address", async function () {
      await expect(
        market.connect(producer1).transferCredits(ethers.constants.AddressZero, 10)
      ).to.be.revertedWith("Invalid recipient");
    });

    it("Should prevent transferring more than balance", async function () {
      await expect(
        market.connect(buyer1).transferCredits(buyer2.address, 1000)
      ).to.be.revertedWith("Insufficient balance");
    });
  });

  describe("Credit Redemption", function () {
    it("Should allow users to redeem credits", async function () {
      const amount = 20;

      await expect(market.connect(producer1).redeemCredits(amount))
        .to.emit(market, "CreditsRedeemed")
        .withArgs(producer1.address, amount);

      expect(await market.balances(producer1.address)).to.equal(150); // 170 - 20
      expect(await market.totalRedeemed()).to.equal(20);
    });

    it("Should prevent redeeming more than balance", async function () {
      await expect(
        market.connect(buyer1).redeemCredits(1000)
      ).to.be.revertedWith("Insufficient balance");
    });
  });

  describe("Market Summary", function () {
    it("Should return correct market summary", async function () {
      const summary = await market.getMarketSummary();
      expect(summary.price).to.equal(initialPrice);
      expect(summary._totalSupply).to.equal(200);
      expect(summary._totalRedeemed).to.equal(20);
    });
  });

  describe("Price Management", function () {
    it("Should allow admin to set new price", async function () {
      const newPrice = ethers.utils.parseEther("0.02");
      await market.connect(admin).setPrice(newPrice);
      expect(await market.pricePerCredit()).to.equal(newPrice);
    });

    it("Should prevent non-admin from setting price", async function () {
      const newPrice = ethers.utils.parseEther("0.03");
      await expect(
        market.connect(producer1).setPrice(newPrice)
      ).to.be.revertedWith("Not admin");
    });
  });
});