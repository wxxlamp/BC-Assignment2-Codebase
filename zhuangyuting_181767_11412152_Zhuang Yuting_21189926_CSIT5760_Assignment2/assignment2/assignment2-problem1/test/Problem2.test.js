const { expect } = require("chai");
const { ethers } = require("hardhat");

// Test suite for the EnergyCredits contract
describe("EnergyCredits", function () {
  let EnergyCredits;         // Contract factory
  let energyContract;        // Deployed contract instance
  let admin, producer1, producer2, user1, user2; // Test accounts
  
  const initialPrice = ethers.parseEther("0.01"); // 0.01 ETH per credit

  // Runs before each test case, setting up a fresh contract instance
  beforeEach(async function () {
    [admin, producer1, producer2, user1, user2] = await ethers.getSigners();
    EnergyCredits = await ethers.getContractFactory("EnergyCredits");
    energyContract = await EnergyCredits.connect(admin).deploy(initialPrice);
    // 可选：显式等待部署确认（提升测试稳定性，避免合约未就绪）
    await energyContract.waitForDeployment();
  });

  // Verify admin is set and initial price is correct post-deployment
  it("should set admin and initial price correctly", async function () {
    expect(await energyContract.admin()).to.equal(admin.address);
    expect(await energyContract.pricePerCredit()).to.equal(initialPrice);
  });

  // Test admin can register a producer, emitting the correct event
  it("admin should be able to register a producer", async function () {
    await expect(energyContract.connect(admin).registerProducer(producer1.address))
      .to.emit(energyContract, "ProducerRegistered")
      .withArgs(producer1.address);

    expect(await energyContract.registeredProducer(producer1.address)).to.be.true;
  });

  // Test that only registered producers can mint credits
  it("registered producer should be able to mint credits", async function () {
    await energyContract.connect(admin).registerProducer(producer1.address);
    await energyContract.connect(producer1).mintCredits(100);

    expect(await energyContract.totalSupply()).to.equal(100);
  });

  // Test users can buy credits by sending the correct ETH value
  it("users should be able to buy credits with ETH", async function () {
    const amount = 5;
    const value = initialPrice * BigInt(amount); // BigInt 乘法适配 v6

    await expect(energyContract.connect(user1).buyCredits(amount, { value }))
      .to.emit(energyContract, "CreditsBought")
      .withArgs(user1.address, amount, value);

    expect(await energyContract.balanceOf(user1.address)).to.equal(amount);
  });

  // Test credit transfer functionality between accounts
  it("should allow transfer of credits between addresses", async function () {
    await energyContract.connect(admin).registerProducer(producer1.address);
    await energyContract.connect(producer1).mintCredits(50);

    await expect(energyContract.connect(producer1).transferCredits(user1.address, 20))
      .to.emit(energyContract, "CreditsTransferred")
      .withArgs(producer1.address, user1.address, 20);

    expect(await energyContract.balanceOf(user1.address)).to.equal(20);
    expect(await energyContract.balanceOf(producer1.address)).to.equal(30);
  });

  // Test producers can redeem their credits
  it("producers should be able to redeem credits", async function () {
    await energyContract.connect(admin).registerProducer(producer1.address);
    await energyContract.connect(producer1).mintCredits(50);

    await expect(energyContract.connect(producer1).redeemCredits(30))
      .to.emit(energyContract, "CreditsRedeemed")
      .withArgs(producer1.address, 30);

    expect(await energyContract.balanceOf(producer1.address)).to.equal(20);
    expect(await energyContract.totalRedeemed()).to.equal(30);
  });

  // Test admin can update the price per credit
  it("admin should be able to update the price per credit", async function () {
    const newPrice = ethers.parseEther("0.02");
    await energyContract.connect(admin).setPrice(newPrice);
    expect(await energyContract.pricePerCredit()).to.equal(newPrice);
  });

  // 彻底修复：Admin can withdraw ETH from the contract（核心修改）
  it("admin should be able to withdraw ETH from the contract", async function () {
    const amount = 5;
    const value = initialPrice * BigInt(amount);

    // 1. User1 购买 credits，给合约充值 ETH
    await energyContract.connect(user1).buyCredits(amount, { value });

    // 2. 关键修复：v6 必须用 getAddress() 异步获取合约地址（不能直接用 .address）
    const contractAddress = await energyContract.getAddress();

    // 3. 查询合约充值后的余额（用获取到的有效地址）
    const contractBalanceBefore = await ethers.provider.getBalance(contractAddress);

    // 4. 执行提现操作
    await energyContract.connect(admin).withdraw(admin.address, value);

    // 5. 查询提现后的合约余额（统一用同一个有效地址）
    const contractBalanceAfter = await ethers.provider.getBalance(contractAddress);

    // 6. 验证合约余额减少量 = 提现金额（BigInt 减法适配 v6）
    expect(contractBalanceBefore - contractBalanceAfter).to.equal(value);
  });

  // Test market summary data is correctly calculated
  it("getMarketSummary should return correct data", async function () {
    await energyContract.connect(admin).registerProducer(producer1.address);
    await energyContract.connect(producer1).mintCredits(50);
    await energyContract.connect(producer1).redeemCredits(20);

    const summary = await energyContract.getMarketSummary();
    expect(summary.circulatingSupply).to.equal(30); // 50 minted - 20 redeemed
  });
});