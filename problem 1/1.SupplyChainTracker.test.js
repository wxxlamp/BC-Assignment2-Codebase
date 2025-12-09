const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let supplyChainTracker;
  let manufacturer, distributor, retailer, unauthorized;

  beforeEach(async function () {
    [manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();

    const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    supplyChainTracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    await supplyChainTracker.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should deploy with correct roles", async function () {
      expect(await supplyChainTracker.manufacturer()).to.equal(manufacturer.address);
      expect(await supplyChainTracker.distributor()).to.equal(distributor.address);
      expect(await supplyChainTracker.retailer()).to.equal(retailer.address);
    });

    it("Should reject deployment with zero addresses", async function () {
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");

      await expect(
        SupplyChainTracker.deploy(ethers.ZeroAddress, distributor.address, retailer.address)
      ).to.be.revertedWith("manufacturer is zero address");
    });
  });

  describe("Access Control", function () {
    it("Should allow authorized roles to update status", async function () {
      await expect(supplyChainTracker.connect(manufacturer).updateStatus("Manufactured"))
        .to.emit(supplyChainTracker, "StatusUpdated");

      await expect(supplyChainTracker.connect(distributor).updateStatus("Shipped"))
        .to.emit(supplyChainTracker, "StatusUpdated");

      await expect(supplyChainTracker.connect(retailer).updateStatus("Delivered"))
        .to.emit(supplyChainTracker, "StatusUpdated");
    });

    it("Should reject unauthorized status updates", async function () {
      await expect(
        supplyChainTracker.connect(unauthorized).updateStatus("Unauthorized")
      ).to.be.revertedWith("not authorized");
    });

    it("Should reject empty status updates", async function () {
      await expect(
        supplyChainTracker.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("empty status");
    });
  });

  describe("Reward System Tests", function () {
    it("Should reward participants for status updates", async function () {
      await supplyChainTracker.connect(manufacturer).updateStatus("Manufactured");
      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(1);

      await supplyChainTracker.connect(distributor).updateStatus("Shipped");
      expect(await supplyChainTracker.getRewardBalance(distributor.address)).to.equal(1);
    });

    it("Should accumulate rewards correctly", async function () {
      await supplyChainTracker.connect(manufacturer).updateStatus("Status 1");
      await supplyChainTracker.connect(manufacturer).updateStatus("Status 2");

      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(2);
    });
  });

  describe("History Management Tests", function () {
    it("Should maintain status history in correct order", async function () {
      await supplyChainTracker.connect(manufacturer).updateStatus("First");
      await supplyChainTracker.connect(distributor).updateStatus("Second");

      const history = await supplyChainTracker.getHistory();
      expect(history).to.have.lengthOf(2);
      expect(history[0]).to.equal("First");
      expect(history[1]).to.equal("Second");
    });
  });

  describe("Edge Cases", function () {
    it("Should handle multiple identical status updates", async function () {
      await supplyChainTracker.connect(manufacturer).updateStatus("Same");
      await supplyChainTracker.connect(manufacturer).updateStatus("Same");

      const history = await supplyChainTracker.getHistory();
      expect(history).to.have.lengthOf(2);
      expect(history[0]).to.equal("Same");
      expect(history[1]).to.equal("Same");
    });
  });

  describe("Gas Tests", function () {
    it("Should have reasonable gas costs", async function () {
      const tx = await supplyChainTracker.connect(manufacturer).updateStatus("Gas Test");
      const receipt = await tx.wait();
      expect(receipt.gasUsed).to.be.lessThan(100000);
    });
  });
});