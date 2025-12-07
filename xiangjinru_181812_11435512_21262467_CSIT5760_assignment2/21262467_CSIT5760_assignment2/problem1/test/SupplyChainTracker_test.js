const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let supplyChain;
  let manufacturer, distributor, retailer, nonAuthorized; // Test accounts

  // Initialize test accounts before deploying contract
  beforeEach(async function () {
    [manufacturer, distributor, retailer, nonAuthorized] = await ethers.getSigners();

    // Deploy SupplyChainTracker contract with 3 authorized role addresses
    const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    supplyChain = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    await supplyChain.deployed();
  });

  // Unit test 1: Verify authorized roles initialized by constructor are correct
  it("should initialize authorized roles correctly", async function () {
    expect(await supplyChain.manufacturer()).to.equal(manufacturer.address);
    expect(await supplyChain.distributor()).to.equal(distributor.address);
    expect(await supplyChain.retailer()).to.equal(retailer.address);
  });

  // Unit test 2: Authorized role (manufacturer) can update status successfully and earn reward
  it("should allow manufacturer to update status and earn reward", async function () {
    const newStatus = "Produced: Batch #123";
    
    // Listen for StatusUpdated event to verify event emission
    const statusUpdateTx = await supplyChain.connect(manufacturer).updateStatus(newStatus);
    await expect(statusUpdateTx)
      .to.emit(supplyChain, "StatusUpdated")
      .withArgs(manufacturer.address, newStatus, await getBlockTimestamp());

    // Verify status history is added
    const history = await supplyChain.getHistory();
    expect(history.length).to.equal(1);
    expect(history[0]).to.equal(newStatus);

    // Verify reward balance is correct (10 rewards per update)
    const rewardBalance = await supplyChain.getRewardBalance(manufacturer.address);
    expect(rewardBalance).to.equal(10);
  });

  // Unit test 3: Non-authorized role cannot update status
  it("should reject status update from non-authorized account", async function () {
    await expect(
      supplyChain.connect(nonAuthorized).updateStatus("Invalid Status")
    ).to.be.revertedWith("Only authorized roles can update");
  });

  // Unit test 4: Empty status update is rejected
  it("should reject empty status update", async function () {
    await expect(
      supplyChain.connect(distributor).updateStatus("")
    ).to.be.revertedWith("Status cannot be empty");
  });

  // Integration test: Multi-role continuous status updates, verify history and reward accumulation
  it("should track multi-role status updates and total rewards", async function () {
    // Manufacturer updates status
    await supplyChain.connect(manufacturer).updateStatus("Produced: Batch #123");
    // Distributor updates status
    await supplyChain.connect(distributor).updateStatus("Shipped: To Retailer A");
    // Retailer updates status
    await supplyChain.connect(retailer).updateStatus("Delivered: Store #456");

    // Verify history length is 3
    const history = await supplyChain.getHistory();
    expect(history.length).to.equal(3);

    // Verify reward balance of each role (10 each)
    expect(await supplyChain.getRewardBalance(manufacturer.address)).to.equal(10);
    expect(await supplyChain.getRewardBalance(distributor.address)).to.equal(10);
    expect(await supplyChain.getRewardBalance(retailer.address)).to.equal(10);
  });

  // Helper function: Get current block timestamp (for event verification)
  async function getBlockTimestamp() {
    const blockNumBefore = await ethers.provider.getBlockNumber();
    const blockBefore = await ethers.provider.getBlock(blockNumBefore);
    return blockBefore.timestamp;
  }
});