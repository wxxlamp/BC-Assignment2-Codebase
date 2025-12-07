const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let SupplyChainTracker;
  let tracker;
  let owner, manufacturer, distributor, retailer, unauthorized;

  const productId = ethers.id("PRODUCT_001");

  // Solidity enum Role { Manufacturer, Distributor, Retailer, None }
  // → values: 0, 1, 2, 3
  const ROLE = {
    Manufacturer: 0,
    Distributor: 1,
    Retailer: 2,
    None: 3
  };

  beforeEach(async function () {
    [owner, manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();

    SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    tracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    await tracker.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should set correct roles and emit RolesInitialized event", async function () {
      await expect(tracker.deploymentTransaction())
        .to.emit(tracker, "RolesInitialized")
        .withArgs(manufacturer.address, distributor.address, retailer.address);

      // Verify stored addresses (if made public)
      if (await tracker.manufacturer) {
        expect(await tracker.manufacturer()).to.equal(manufacturer.address);
        expect(await tracker.distributor()).to.equal(distributor.address);
        expect(await tracker.retailer()).to.equal(retailer.address);
      }
    });

    it("Should revert if any role address is zero", async function () {
      await expect(
        SupplyChainTracker.deploy(ethers.ZeroAddress, distributor.address, retailer.address)
      ).to.be.revertedWith("Zero address not allowed");
    });
  });

  describe("Token Metadata", function () {
    it("Should have correct name and symbol", async function () {
      expect(await tracker.name()).to.equal("SupplyChainRewardToken");
      expect(await tracker.symbol()).to.equal("SCRT");
    });
  });

  describe("updateStatus", function () {
    it("Should allow manufacturer to update with valid status", async function () {
      const tx = await tracker.connect(manufacturer).updateStatus(productId, "Produced");
      const timestamp = (await ethers.provider.getBlock(tx.blockNumber)).timestamp;

      await expect(tx)
        .to.emit(tracker, "StatusUpdated")
        .withArgs(productId, manufacturer.address, ROLE.Manufacturer, "Produced", timestamp);

      expect(await tracker.balanceOf(manufacturer.address)).to.equal(await tracker.REWARD_PER_UPDATE());
    });

    it("Should allow distributor to update with valid status", async function () {
      await tracker.connect(distributor).updateStatus(productId, "In transit");
      expect(await tracker.balanceOf(distributor.address)).to.equal(await tracker.REWARD_PER_UPDATE());
    });

    it("Should allow retailer to update with valid status", async function () {
      await tracker.connect(retailer).updateStatus(productId, "On shelf");
      expect(await tracker.balanceOf(retailer.address)).to.equal(await tracker.REWARD_PER_UPDATE());
    });

    it("Should reject empty status", async function () {
      await expect(tracker.connect(manufacturer).updateStatus(productId, ""))
        .to.be.revertedWith("Status cannot be empty");
    });

    it("Should reject unauthorized addresses", async function () {
      await expect(tracker.connect(unauthorized).updateStatus(productId, "Produced"))
        .to.be.revertedWith("Unauthorized: not an authorized role");
    });

    it("Should reject invalid status for manufacturer", async function () {
      await expect(tracker.connect(manufacturer).updateStatus(productId, "Shipped to retailer"))
        .to.be.revertedWith("Manufacturer: invalid status");
    });

    it("Should reject invalid status for distributor", async function () {
      await expect(tracker.connect(distributor).updateStatus(productId, "Sold to customer"))
        .to.be.revertedWith("Distributor: invalid status");
    });

    it("Should reject invalid status for retailer", async function () {
      await expect(tracker.connect(retailer).updateStatus(productId, "Packaged"))
        .to.be.revertedWith("Retailer: invalid status");
    });

    it("Should mint reward on every valid update", async function () {
      const reward = await tracker.REWARD_PER_UPDATE();
      await tracker.connect(manufacturer).updateStatus(productId, "Produced");
      await tracker.connect(distributor).updateStatus(productId, "In transit");
      await tracker.connect(retailer).updateStatus(productId, "Sold to customer");

      expect(await tracker.balanceOf(manufacturer.address)).to.equal(reward);
      expect(await tracker.balanceOf(distributor.address)).to.equal(reward);
      expect(await tracker.balanceOf(retailer.address)).to.equal(reward);
      expect(await tracker.totalSupply()).to.equal(reward * 3n);
    });
  });

  describe("getProductHistory", function () {
    it("Should return empty history for new product", async function () {
      const history = await tracker.getProductHistory(productId);
      expect(history.length).to.equal(0);
    });

    it("Should record and return full history", async function () {
      await tracker.connect(manufacturer).updateStatus(productId, "Produced");
      await tracker.connect(distributor).updateStatus(productId, "In transit");
      await tracker.connect(retailer).updateStatus(productId, "Sold to customer");

      const history = await tracker.getProductHistory(productId);
      expect(history.length).to.equal(3);

      expect(history[0].updater).to.equal(manufacturer.address);
      expect(history[0].updaterRole).to.equal(ROLE.Manufacturer);
      expect(history[0].status).to.equal("Produced");

      expect(history[1].updater).to.equal(distributor.address);
      expect(history[1].updaterRole).to.equal(ROLE.Distributor);
      expect(history[1].status).to.equal("In transit");

      expect(history[2].updater).to.equal(retailer.address);
      expect(history[2].updaterRole).to.equal(ROLE.Retailer);
      expect(history[2].status).to.equal("Sold to customer");
    });
  });

  describe("getRewardBalance", function () {
    it("Should return correct balance", async function () {
      await tracker.connect(manufacturer).updateStatus(productId, "Produced");
      const balance = await tracker.getRewardBalance(manufacturer.address);
      expect(balance).to.equal(await tracker.REWARD_PER_UPDATE());
    });

    it("Should revert for zero address", async function () {
      await expect(tracker.getRewardBalance(ethers.ZeroAddress))
        .to.be.revertedWith("Invalid participant address");
    });
  });
});