const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-network-helpers");

describe("SupplyChainTracker", function () {
  // Fixture for deploying contract
  async function deploySupplyChainFixture() {
    const [owner, manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();

    const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    const tracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );

    return { tracker, owner, manufacturer, distributor, retailer, unauthorized };
  }

  describe("Deployment", function () {
    it("Should correctly set three authorized roles", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainFixture);

      expect(await tracker.manufacturer()).to.equal(manufacturer.address);
      expect(await tracker.distributor()).to.equal(distributor.address);
      expect(await tracker.retailer()).to.equal(retailer.address);
    });

    it("Should reject zero address", async function () {
      const [owner, manufacturer, distributor] = await ethers.getSigners();
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");

      await expect(
        SupplyChainTracker.deploy(ethers.ZeroAddress, distributor.address, manufacturer.address)
      ).to.be.revertedWith("Invalid manufacturer address");
    });

    it("Should reject duplicate addresses", async function () {
      const [owner, manufacturer] = await ethers.getSigners();
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");

      await expect(
        SupplyChainTracker.deploy(manufacturer.address, manufacturer.address, manufacturer.address)
      ).to.be.revertedWith("Addresses must be unique");
    });
  });

  describe("Status Updates", function () {
    it("Manufacturer should be able to update status", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await expect(tracker.connect(manufacturer).updateStatus("Packaged"))
        .to.emit(tracker, "StatusUpdated")
        .withArgs(manufacturer.address, "Packaged", await ethers.provider.getBlock('latest').then(b => b.timestamp + 1), 10);

      const history = await tracker.getHistory();
      expect(history[0]).to.equal("Packaged");
    });

    it("Distributor should be able to update status", async function () {
      const { tracker, distributor } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(distributor).updateStatus("In transit");
      const history = await tracker.getHistory();
      expect(history[0]).to.equal("In transit");
    });

    it("Retailer should be able to update status", async function () {
      const { tracker, retailer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(retailer).updateStatus("Delivered");
      const history = await tracker.getHistory();
      expect(history[0]).to.equal("Delivered");
    });

    it("Unauthorized user should not be able to update status", async function () {
      const { tracker, unauthorized } = await loadFixture(deploySupplyChainFixture);

      await expect(
        tracker.connect(unauthorized).updateStatus("Illegal update")
      ).to.be.revertedWith("Unauthorized: Only authorized roles can update");
    });

    it("Should reject empty status", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await expect(
        tracker.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("Status cannot be empty");
    });

    it("Should reject status that is too long", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);
      const longStatus = "a".repeat(257);

      await expect(
        tracker.connect(manufacturer).updateStatus(longStatus)
      ).to.be.revertedWith("Status too long");
    });
  });

  describe("Reward Mechanism", function () {
    it("Should grant reward after status update", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(manufacturer).updateStatus("Packaged");
      const balance = await tracker.getRewardBalance(manufacturer.address);
      expect(balance).to.equal(10);
    });

    it("Should accumulate rewards from multiple updates", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(manufacturer).updateStatus("Packaged");
      await tracker.connect(manufacturer).updateStatus("Quality check passed");
      await tracker.connect(manufacturer).updateStatus("Ready to ship");

      const balance = await tracker.getRewardBalance(manufacturer.address);
      expect(balance).to.equal(30);
    });

    it("Should track rewards separately for different roles", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(manufacturer).updateStatus("Packaged");
      await tracker.connect(distributor).updateStatus("In transit");
      await tracker.connect(retailer).updateStatus("Delivered");

      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(10);
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(10);
      expect(await tracker.getRewardBalance(retailer.address)).to.equal(10);
    });

    it("Should emit RewardCredited event", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await expect(tracker.connect(manufacturer).updateStatus("Packaged"))
        .to.emit(tracker, "RewardCredited")
        .withArgs(manufacturer.address, 10, 10);
    });
  });

  describe("History Queries", function () {
    it("Should return complete history", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(manufacturer).updateStatus("Packaged");
      await tracker.connect(distributor).updateStatus("In transit");
      await tracker.connect(retailer).updateStatus("Delivered");

      const history = await tracker.getHistory();
      expect(history.length).to.equal(3);
      expect(history[0]).to.equal("Packaged");
      expect(history[1]).to.equal("In transit");
      expect(history[2]).to.equal("Delivered");
    });

    it("Should return correct history length", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(manufacturer).updateStatus("Status 1");
      await tracker.connect(manufacturer).updateStatus("Status 2");

      expect(await tracker.getHistoryLength()).to.equal(2);
    });

    it("Should return specific status by index", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(manufacturer).updateStatus("First status");
      await tracker.connect(manufacturer).updateStatus("Second status");

      expect(await tracker.getStatusAtIndex(0)).to.equal("First status");
      expect(await tracker.getStatusAtIndex(1)).to.equal("Second status");
    });

    it("Should revert on index out of bounds", async function () {
      const { tracker, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await tracker.connect(manufacturer).updateStatus("Only status");

      await expect(
        tracker.getStatusAtIndex(1)
      ).to.be.revertedWith("Index out of bounds");
    });
  });

  describe("Authorization Checks", function () {
    it("Should correctly identify authorized addresses", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainFixture);

      expect(await tracker.isAuthorized(manufacturer.address)).to.be.true;
      expect(await tracker.isAuthorized(distributor.address)).to.be.true;
      expect(await tracker.isAuthorized(retailer.address)).to.be.true;
    });

    it("Should correctly identify unauthorized addresses", async function () {
      const { tracker, unauthorized } = await loadFixture(deploySupplyChainFixture);

      expect(await tracker.isAuthorized(unauthorized.address)).to.be.false;
    });
  });

  describe("Integration Test: Complete Supply Chain Flow", function () {
    it("Should track complete flow from manufacturing to delivery", async function () {
      const { tracker, manufacturer, distributor, retailer } = await loadFixture(deploySupplyChainFixture);

      // Manufacturer phase
      await tracker.connect(manufacturer).updateStatus("Raw material procurement");
      await tracker.connect(manufacturer).updateStatus("In production");
      await tracker.connect(manufacturer).updateStatus("Quality check passed");
      await tracker.connect(manufacturer).updateStatus("Packaged");

      // Distributor phase
      await tracker.connect(distributor).updateStatus("Received");
      await tracker.connect(distributor).updateStatus("In transit");
      await tracker.connect(distributor).updateStatus("Arrived at warehouse");

      // Retailer phase
      await tracker.connect(retailer).updateStatus("On shelf");
      await tracker.connect(retailer).updateStatus("Sold");
      await tracker.connect(retailer).updateStatus("Delivered to customer");

      const history = await tracker.getHistory();
      expect(history.length).to.equal(10);

      // Verify rewards
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(40);
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(30);
      expect(await tracker.getRewardBalance(retailer.address)).to.equal(30);
    });
  });
});
