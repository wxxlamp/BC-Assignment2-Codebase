const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");

describe("SupplyChainTracker", function () {
  async function deploySupplyChainTrackerFixture() {
    const [manufacturer, distributor, retailer, other] = await ethers.getSigners();
    
    const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    const tracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    
    return { tracker, manufacturer, distributor, retailer, other };
  }

  describe("Deployment", function () {
    it("Should set the correct authorized roles", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      expect(await tracker.manufacturer()).to.equal(manufacturer.address);
      expect(await tracker.distributor()).to.equal(distributor.address);
      expect(await tracker.retailer()).to.equal(retailer.address);
    });

    it("Should fail with zero address for manufacturer", async function () {
      const [, distributor, retailer] = await ethers.getSigners();
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      
      await expect(
        SupplyChainTracker.deploy(ethers.ZeroAddress, distributor.address, retailer.address)
      ).to.be.revertedWith("Manufacturer address cannot be zero");
    });

    it("Should fail with zero address for distributor", async function () {
      const [manufacturer, , retailer] = await ethers.getSigners();
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      
      await expect(
        SupplyChainTracker.deploy(manufacturer.address, ethers.ZeroAddress, retailer.address)
      ).to.be.revertedWith("Distributor address cannot be zero");
    });

    it("Should fail with zero address for retailer", async function () {
      const [manufacturer, distributor] = await ethers.getSigners();
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      
      await expect(
        SupplyChainTracker.deploy(manufacturer.address, distributor.address, ethers.ZeroAddress)
      ).to.be.revertedWith("Retailer address cannot be zero");
    });

    it("Should have correct reward amount constant", async function () {
      const { tracker } = await loadFixture(deploySupplyChainTrackerFixture);
      
      expect(await tracker.REWARD_AMOUNT()).to.equal(ethers.parseEther("100"));
    });
  });

  describe("Status Updates", function () {
    it("Should allow manufacturer to update status", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const status = "Product manufactured";
      
      await expect(tracker.connect(manufacturer).updateStatus(status))
        .to.emit(tracker, "StatusUpdated")
        .withArgs(manufacturer.address, status, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));
      
      const history = await tracker.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal(status);
    });

    it("Should allow distributor to update status", async function () {
      const { tracker, distributor } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const status = "Product shipped";
      
      await expect(tracker.connect(distributor).updateStatus(status))
        .to.emit(tracker, "StatusUpdated");
      
      const history = await tracker.getHistory();
      expect(history[0]).to.equal(status);
    });

    it("Should allow retailer to update status", async function () {
      const { tracker, retailer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const status = "Product delivered";
      
      await expect(tracker.connect(retailer).updateStatus(status))
        .to.emit(tracker, "StatusUpdated");
      
      const history = await tracker.getHistory();
      expect(history[0]).to.equal(status);
    });

    it("Should fail when unauthorized user tries to update", async function () {
      const { tracker, other } = await loadFixture(deploySupplyChainTrackerFixture);
      
      await expect(
        tracker.connect(other).updateStatus("Unauthorized update")
      ).to.be.revertedWith("Only authorized roles can update status");
    });

    it("Should fail with empty status", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      await expect(
        tracker.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("Status cannot be empty");
    });

    it("Should maintain chronological order of updates", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      await tracker.connect(manufacturer).updateStatus("Manufactured");
      await tracker.connect(distributor).updateStatus("In transit");
      await tracker.connect(retailer).updateStatus("Delivered");
      
      const history = await tracker.getHistory();
      expect(history.length).to.equal(3);
      expect(history[0]).to.equal("Manufactured");
      expect(history[1]).to.equal("In transit");
      expect(history[2]).to.equal("Delivered");
    });
  });

  describe("Reward Distribution", function () {
    it("Should distribute rewards on status update", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const rewardAmount = await tracker.REWARD_AMOUNT();
      
      await expect(tracker.connect(manufacturer).updateStatus("Manufactured"))
        .to.emit(tracker, "RewardDistributed")
        .withArgs(manufacturer.address, rewardAmount);
      
      expect(await tracker.rewardBalances(manufacturer.address)).to.equal(rewardAmount);
    });

    it("Should accumulate rewards for multiple updates", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const rewardAmount = await tracker.REWARD_AMOUNT();
      
      await tracker.connect(manufacturer).updateStatus("Manufactured");
      await tracker.connect(manufacturer).updateStatus("Quality checked");
      await tracker.connect(manufacturer).updateStatus("Packaged");
      
      expect(await tracker.rewardBalances(manufacturer.address)).to.equal(rewardAmount * BigInt(3));
    });

    it("Should distribute rewards to different roles independently", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const rewardAmount = await tracker.REWARD_AMOUNT();
      
      await tracker.connect(manufacturer).updateStatus("Manufactured");
      await tracker.connect(distributor).updateStatus("Shipped");
      await tracker.connect(retailer).updateStatus("Delivered");
      
      expect(await tracker.rewardBalances(manufacturer.address)).to.equal(rewardAmount);
      expect(await tracker.rewardBalances(distributor.address)).to.equal(rewardAmount);
      expect(await tracker.rewardBalances(retailer.address)).to.equal(rewardAmount);
    });
  });

  describe("History Tracking", function () {
    it("Should return empty history initially", async function () {
      const { tracker } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const history = await tracker.getHistory();
      expect(history.length).to.equal(0);
    });

    it("Should return complete history", async function () {
      const { tracker, manufacturer, distributor } = await loadFixture(deploySupplyChainTrackerFixture);
      
      await tracker.connect(manufacturer).updateStatus("Status 1");
      await tracker.connect(distributor).updateStatus("Status 2");
      await tracker.connect(manufacturer).updateStatus("Status 3");
      
      const history = await tracker.getHistory();
      expect(history.length).to.equal(3);
      expect(history[0]).to.equal("Status 1");
      expect(history[1]).to.equal("Status 2");
      expect(history[2]).to.equal("Status 3");
    });

    it("Should return correct history length", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      expect(await tracker.getHistoryLength()).to.equal(0);
      
      await tracker.connect(manufacturer).updateStatus("Update 1");
      expect(await tracker.getHistoryLength()).to.equal(1);
      
      await tracker.connect(manufacturer).updateStatus("Update 2");
      expect(await tracker.getHistoryLength()).to.equal(2);
    });
  });

  describe("Reward Balance Queries", function () {
    it("Should return zero balance for address with no rewards", async function () {
      const { tracker, other } = await loadFixture(deploySupplyChainTrackerFixture);
      
      expect(await tracker.getRewardBalance(other.address)).to.equal(0);
    });

    it("Should return correct balance after updates", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const rewardAmount = await tracker.REWARD_AMOUNT();
      
      await tracker.connect(manufacturer).updateStatus("Update 1");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(rewardAmount);
      
      await tracker.connect(manufacturer).updateStatus("Update 2");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(rewardAmount * BigInt(2));
    });
  });

  describe("Integration Tests", function () {
    it("Should handle complete supply chain workflow", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      const rewardAmount = await tracker.REWARD_AMOUNT();
      
      // Manufacturer creates product
      await tracker.connect(manufacturer).updateStatus("Raw materials received");
      await tracker.connect(manufacturer).updateStatus("Product manufactured");
      await tracker.connect(manufacturer).updateStatus("Quality control passed");
      
      // Distributor handles shipping
      await tracker.connect(distributor).updateStatus("Picked up from manufacturer");
      await tracker.connect(distributor).updateStatus("In transit to retailer");
      
      // Retailer receives product
      await tracker.connect(retailer).updateStatus("Received at warehouse");
      await tracker.connect(retailer).updateStatus("Available for sale");
      
      // Verify history
      const history = await tracker.getHistory();
      expect(history.length).to.equal(7);
      expect(history[0]).to.equal("Raw materials received");
      expect(history[6]).to.equal("Available for sale");
      
      // Verify rewards
      expect(await tracker.rewardBalances(manufacturer.address)).to.equal(rewardAmount * BigInt(3));
      expect(await tracker.rewardBalances(distributor.address)).to.equal(rewardAmount * BigInt(2));
      expect(await tracker.rewardBalances(retailer.address)).to.equal(rewardAmount * BigInt(2));
      
      // Verify total history length
      expect(await tracker.getHistoryLength()).to.equal(7);
    });

    it("Should handle multiple products tracking (simulated)", async function () {
      const { tracker, manufacturer, distributor } = await loadFixture(deploySupplyChainTrackerFixture);
      
      // Product 1
      await tracker.connect(manufacturer).updateStatus("Product A: Manufactured");
      await tracker.connect(distributor).updateStatus("Product A: Shipped");
      
      // Product 2
      await tracker.connect(manufacturer).updateStatus("Product B: Manufactured");
      await tracker.connect(distributor).updateStatus("Product B: Shipped");
      
      const history = await tracker.getHistory();
      expect(history.length).to.equal(4);
      
      const rewardAmount = await tracker.REWARD_AMOUNT();
      expect(await tracker.rewardBalances(manufacturer.address)).to.equal(rewardAmount * BigInt(2));
      expect(await tracker.rewardBalances(distributor.address)).to.equal(rewardAmount * BigInt(2));
    });

    it("Should maintain immutable history", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainTrackerFixture);
      
      await tracker.connect(manufacturer).updateStatus("First update");
      const history1 = await tracker.getHistory();
      
      await tracker.connect(manufacturer).updateStatus("Second update");
      const history2 = await tracker.getHistory();
      
      // First entry should remain unchanged
      expect(history2[0]).to.equal(history1[0]);
      expect(history2[0]).to.equal("First update");
      expect(history2[1]).to.equal("Second update");
    });
  });
});
