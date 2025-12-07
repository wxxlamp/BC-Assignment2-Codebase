const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EnergyCreditTrader", function () {
  let energyTrader;
  let admin, producer, user1, user2; // Test accounts
  const INITIAL_PRICE = ethers.utils.parseEther("0.001"); // Initial price: 0.001 ETH/credit

  beforeEach(async function () {
    [admin, producer, user1, user2] = await ethers.getSigners();

    // Deploy contract with initial price
    const EnergyCreditTrader = await ethers.getContractFactory("EnergyCreditTrader");
    energyTrader = await EnergyCreditTrader.deploy(INITIAL_PRICE);
    await energyTrader.deployed();
  });

  // Unit test 1: Verify admin and initial price are set correctly
  it("should set admin and initial price correctly", async function () {
    expect(await energyTrader.admin()).to.equal(admin.address);
    expect(await energyTrader.creditPrice()).to.equal(INITIAL_PRICE);
  });

  // Unit test 2: Admin can register producer successfully
  it("should allow admin to register producer", async function () {
    const registerTx = await energyTrader.connect(admin).registerProducer(producer.address);
    await expect(registerTx)
      .to.emit(energyTrader, "ProducerRegistered")
      .withArgs(producer.address);

    expect(await energyTrader.isRegisteredProducer(producer.address)).to.equal(true);
  });

  // Unit test 3: Non-admin cannot register producer
  it("should reject producer registration from non-admin", async function () {
    await expect(
      energyTrader.connect(user1).registerProducer(producer.address)
    ).to.be.revertedWith("Only admin");
  });

  // Unit test 4: Registered producer can mint credits successfully, total supply increases
  it("should allow registered producer to mint credits", async function () {
    // Register producer first
    await energyTrader.connect(admin).registerProducer(producer.address);
    
    const mintAmount = 100; // Mint 100 credits
    const mintTx = await energyTrader.connect(producer).mintCredits(mintAmount);
    
    await expect(mintTx)
      .to.emit(energyTrader, "CreditsMinted")
      .withArgs(producer.address, mintAmount);

    // Verify producer balance and total supply
    expect(await energyTrader.creditBalance(producer.address)).to.equal(mintAmount);
    expect(await energyTrader.totalSupply()).to.equal(mintAmount);
  });

  // Integration test: Full workflow of user buy→transfer→redeem credits
  it("should support buy→transfer→redeem workflow", async function () {
    // 1. Admin registers producer and mints credits
    await energyTrader.connect(admin).registerProducer(producer.address);
    await energyTrader.connect(producer).mintCredits(500); // Producer mints 500 credits

    // 2. User1 buys 10 credits (Cost: 10 * 0.001 ETH = 0.01 ETH)
    const buyAmount = 10;
    const totalCost = INITIAL_PRICE.mul(buyAmount);
    const buyTx = await energyTrader.connect(user1).buyCredits(buyAmount, { value: totalCost });
    
    await expect(buyTx)
      .to.emit(energyTrader, "CreditsBought")
      .withArgs(user1.address, buyAmount, totalCost);

    expect(await energyTrader.creditBalance(user1.address)).to.equal(buyAmount);

    // 3. User1 transfers 5 credits to User2
    const transferAmount = 5;
    const transferTx = await energyTrader.connect(user1).transferCredits(user2.address, transferAmount);
    
    await expect(transferTx)
      .to.emit(energyTrader, "CreditsTransferred")
      .withArgs(user1.address, user2.address, transferAmount);

    expect(await energyTrader.creditBalance(user1.address)).to.equal(buyAmount - transferAmount);
    expect(await energyTrader.creditBalance(user2.address)).to.equal(transferAmount);

    // 4. User2 redeems 3 credits
    const redeemAmount = 3;
    const redeemTx = await energyTrader.connect(user2).redeemCredits(redeemAmount);
    
    await expect(redeemTx)
      .to.emit(energyTrader, "CreditsRedeemed")
      .withArgs(user2.address, redeemAmount);

    expect(await energyTrader.creditBalance(user2.address)).to.equal(transferAmount - redeemAmount);
    expect(await energyTrader.totalRedeemed()).to.equal(redeemAmount);
  });
});