const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EnergyCreditMarket", function () {
  let market, admin, producer, buyer, other;
  const initialPriceWei = ethers.parseUnits("0.001", "ether"); // 0.001 ETH per credit

  beforeEach(async () => {
    [admin, producer, buyer, other] = await ethers.getSigners();
    const M = await ethers.getContractFactory("EnergyCreditMarket");
    market = await M.deploy(initialPriceWei);
    await market.waitForDeployment();
  });

  it("initial state correct", async () => {
    expect(await market.admin()).to.equal(admin.address);
    expect(await market.price()).to.equal(initialPriceWei);
  });

  it("only admin can register/remove producer", async () => {
    await expect(market.connect(other).registerProducer(producer.address))
      .to.be.revertedWith("Not admin");

    await expect(market.registerProducer(producer.address))
      .to.emit(market, "ProducerRegistered")
      .withArgs(producer.address);

    expect(await market.isProducer(producer.address)).to.equal(true);

    await expect(market.removeProducer(producer.address))
      .to.emit(market, "ProducerRemoved")
      .withArgs(producer.address);

    expect(await market.isProducer(producer.address)).to.equal(false);
  });

  it("producer can mint credits; totals update", async () => {
    await market.registerProducer(producer.address);

    await expect(market.connect(producer).mintCredits(100))
      .to.emit(market, "CreditsMinted")
      .withArgs(producer.address, 100);

    expect(await market.balance(producer.address)).to.equal(100);
    expect(await market.totalIssued()).to.equal(100);
    expect(await market.totalSupply()).to.equal(100);
  });

  it("non-producer cannot mint", async () => {
    await expect(market.connect(producer).mintCredits(10))
      .to.be.revertedWith("Not a producer");
  });

  it("buyCredits charges correct ETH and refunds excess", async () => {
    const amount = 5n;
    const cost = amount * initialPriceWei;

    const buyerBalBefore = await ethers.provider.getBalance(buyer.address);

    const tx = await market.connect(buyer).buyCredits(amount, {
      value: cost + ethers.parseUnits("0.0005", "ether") // excess
    });

    await expect(tx)
      .to.emit(market, "CreditsPurchased")
      .withArgs(buyer.address, amount, cost);

    expect(await market.balance(buyer.address)).to.equal(amount);
    expect(await market.totalSold()).to.equal(amount);
    expect(await market.totalSupply()).to.equal(amount);

    const buyerBalAfter = await ethers.provider.getBalance(buyer.address);
    expect(buyerBalAfter).to.be.lt(buyerBalBefore); // spent gas + cost
  });

  it("transferCredits moves balances", async () => {
    await market.connect(buyer).buyCredits(10, {
      value: 10n * initialPriceWei
    });

    await expect(market.connect(buyer).transferCredits(other.address, 4))
      .to.emit(market, "CreditsTransferred")
      .withArgs(buyer.address, other.address, 4);

    expect(await market.balance(buyer.address)).to.equal(6);
    expect(await market.balance(other.address)).to.equal(4);
  });

  it("redeemCredits burns and updates totals", async () => {
    await market.connect(buyer).buyCredits(10, {
      value: 10n * initialPriceWei
    });

    await expect(market.connect(buyer).redeemCredits(3))
      .to.emit(market, "CreditsRedeemed")
      .withArgs(buyer.address, 3);

    expect(await market.balance(buyer.address)).to.equal(7);
    expect(await market.totalRedeemed()).to.equal(3);
    expect(await market.totalSupply()).to.equal(7);
  });

    it("admin can setPrice and withdraw", async () => {
    await market.setPrice(2);
    expect(await market.price()).to.equal(2);

    // 先让合约里有 ETH
    await market.connect(buyer).buyCredits(1, { value: 2 });

    const contractBefore = await ethers.provider.getBalance(
        await market.getAddress()
    );

    const tx = await market.withdraw(admin.address, 2);
    await expect(tx)
        .to.emit(market, "Withdrawn")
        .withArgs(admin.address, 2);

    const contractAfter = await ethers.provider.getBalance(
        await market.getAddress()
    );

    expect(contractAfter).to.equal(contractBefore - 2n);
    });

});
