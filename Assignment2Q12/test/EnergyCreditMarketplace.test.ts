// SPDX-License-Identifier: MIT
import { expect } from "chai";
import { ethers } from "hardhat";

describe("EnergyCreditMarketplace (TS tests)", function () {
  let energyFactory: any;
  let energyMarket: any;
  let admin: any;
  let producer: any;
  let buyer: any;

  const pricePerCreditWei = ethers.utils.parseEther("0.001");

  beforeEach(async function () {
    const signers = await ethers.getSigners();
    admin = signers[0];
    producer = signers[1];
    buyer = signers[2];
    energyFactory = await ethers.getContractFactory("EnergyCreditMarketplace");
    energyMarket = await energyFactory.connect(admin).deploy(pricePerCreditWei);
    await energyMarket.deployed();
  });

  it("producer can be registered and mint credits", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(100);
    const prodBalance = await energyMarket.balances(producer.address);
    expect(prodBalance).to.equal(100);
  });

  it("buyer can purchase credits and supply increases", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(100);
    const amount = 10;
    await energyMarket.connect(buyer).buyCredits(amount, { value: pricePerCreditWei.mul(amount) });
    const buyerBalance = await energyMarket.balances(buyer.address);
    expect(buyerBalance).to.equal(amount);
    const summary = await energyMarket.getMarketSummary();
    expect(summary[1]).to.equal(110);
  });

  it("transfer and redeem credits work and totals update", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(50);
    await energyMarket.connect(producer).transferCredits(buyer.address, 20);
    expect(await energyMarket.balances(producer.address)).to.equal(30);
    expect(await energyMarket.balances(buyer.address)).to.equal(20);
    await energyMarket.connect(buyer).redeemCredits(5);
    expect(await energyMarket.balances(buyer.address)).to.equal(15);
    const summary = await energyMarket.getMarketSummary();
    expect(summary[2]).to.equal(5);
  });

  it("admin can update price dynamically", async function () {
    const newPrice = ethers.utils.parseEther("0.002");
    await expect(energyMarket.connect(admin).setPrice(newPrice))
      .to.emit(energyMarket, "PriceUpdated")
      .withArgs(pricePerCreditWei, newPrice);
    const currentPrice = await energyMarket.price();
    expect(currentPrice).to.equal(newPrice);
  });

  it("non-admin cannot update price", async function () {
    const newPrice = ethers.utils.parseEther("0.002");
    await expect(energyMarket.connect(buyer).setPrice(newPrice))
      .to.be.revertedWith("Not admin");
  });

  it("buyer uses new price after price update", async function () {
    const newPrice = ethers.utils.parseEther("0.002");
    await energyMarket.connect(admin).setPrice(newPrice);
    const amount = 5;
    await energyMarket.connect(buyer).buyCredits(amount, { value: newPrice.mul(amount) });
    const buyerBalance = await energyMarket.balances(buyer.address);
    expect(buyerBalance).to.equal(amount);
  });

  it("cannot set price to zero", async function () {
    await expect(energyMarket.connect(admin).setPrice(0))
      .to.be.revertedWith("Price must be greater than zero");
  });

  it("should reject producer registration from non-admin", async function () {
    await expect(
      energyMarket.connect(buyer).registerProducer(producer.address)
    ).to.be.revertedWith("Not admin");
  });

  it("should reject registering zero address as producer", async function () {
    await expect(
      energyMarket.connect(admin).registerProducer(ethers.constants.AddressZero)
    ).to.be.revertedWith("Invalid producer address");
  });

  it("should reject duplicate producer registration", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await expect(
      energyMarket.connect(admin).registerProducer(producer.address)
    ).to.be.revertedWith("Producer already registered");
  });

  it("should reject minting from non-producer", async function () {
    await expect(
      energyMarket.connect(buyer).mintCredits(100)
    ).to.be.revertedWith("Not producer");
  });

  it("should reject minting zero credits", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await expect(
      energyMarket.connect(producer).mintCredits(0)
    ).to.be.revertedWith("Amount must be greater than zero");
  });

  it("should reject buying zero credits", async function () {
    await expect(
      energyMarket.connect(buyer).buyCredits(0, { value: 0 })
    ).to.be.revertedWith("Amount must be greater than zero");
  });

  it("should reject buying credits with insufficient payment", async function () {
    const amount = 10;
    const insufficientPayment = pricePerCreditWei.mul(amount).sub(1);
    await expect(
      energyMarket.connect(buyer).buyCredits(amount, { value: insufficientPayment })
    ).to.be.revertedWith("Insufficient Ether sent");
  });

  it("should reject transfer to zero address", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(100);
    await expect(
      energyMarket.connect(producer).transferCredits(ethers.constants.AddressZero, 10)
    ).to.be.revertedWith("Invalid recipient address");
  });

  it("should reject transferring zero credits", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(100);
    await expect(
      energyMarket.connect(producer).transferCredits(buyer.address, 0)
    ).to.be.revertedWith("Amount must be greater than zero");
  });

  it("should reject transfer with insufficient balance", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(10);
    await expect(
      energyMarket.connect(producer).transferCredits(buyer.address, 100)
    ).to.be.revertedWith("Insufficient balance");
  });

  it("should reject redeeming zero credits", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(100);
    await expect(
      energyMarket.connect(producer).redeemCredits(0)
    ).to.be.revertedWith("Amount must be greater than zero");
  });

  it("should reject redeeming more than balance", async function () {
    await energyMarket.connect(admin).registerProducer(producer.address);
    await energyMarket.connect(producer).mintCredits(10);
    await expect(
      energyMarket.connect(producer).redeemCredits(100)
    ).to.be.revertedWith("Insufficient balance");
  });

  it("should emit events correctly", async function () {
    await expect(energyMarket.connect(admin).registerProducer(producer.address))
      .to.emit(energyMarket, "ProducerRegistered")
      .withArgs(producer.address);
    
    await expect(energyMarket.connect(producer).mintCredits(100))
      .to.emit(energyMarket, "CreditsMinted")
      .withArgs(producer.address, 100);
    
    const amount = 10;
    const payment = pricePerCreditWei.mul(amount);
    await expect(energyMarket.connect(buyer).buyCredits(amount, { value: payment }))
      .to.emit(energyMarket, "CreditsPurchased")
      .withArgs(buyer.address, amount, payment);
    
    await expect(energyMarket.connect(producer).transferCredits(buyer.address, 20))
      .to.emit(energyMarket, "CreditsTransferred")
      .withArgs(producer.address, buyer.address, 20);
    
    await expect(energyMarket.connect(buyer).redeemCredits(5))
      .to.emit(energyMarket, "CreditsRedeemed")
      .withArgs(buyer.address, 5);
  });
});


