const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let SupplyChainTracker;
  let tracker;
  let manufacturer, distributor, retailer, unauthorized;

  beforeEach(async function () {
    [manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();
    SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    tracker = await SupplyChainTracker.deploy(manufacturer.address, distributor.address, retailer.address);
  });

  // Unit Tests
  describe("Deployment", function () {
    it("Should set the correct authorized roles", async function () {
      expect(await tracker.manufacturer()).to.equal(manufacturer.address);
      expect(await tracker.distributor()).to.equal(distributor.address);
      expect(await tracker.retailer()).to.equal(retailer.address);
    });

    it("Should revert if any role address is zero", async function () {
      await expect(SupplyChainTracker.deploy(ethers.ZeroAddress, distributor.address, retailer.address))
        .to.be.revertedWith("Invalid manufacturer address");
    });
  });

  describe("updateStatus", function () {
    it("Should allow manufacturer to update status and earn reward", async function () {
      await tracker.connect(manufacturer).updateStatus("Packaged");
      const history = await tracker.getHistory();
      expect(history[0]).to.equal("Packaged");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(10);
    });

    it("Should revert if unauthorized user tries to update", async function () {
      await expect(tracker.connect(unauthorized).updateStatus("Dispatched"))
        .to.be.revertedWith("Unauthorized role");
    });

    it("Should revert if status is empty", async function () {
      await expect(tracker.connect(manufacturer).updateStatus(""))
        .to.be.revertedWith("Status cannot be empty");
    });

    // Deliberate failing test for failed-then-fixed trace (assume we test allowing empty, but contract reverts)
    //it("Should fail if empty status is allowed (deliberate fail for trace)", async function () {
      //await tracker.connect(manufacturer).updateStatus("");  // This will revert, causing failure
    //});

    it("Should revert on empty status (fixed)", async function () {
      await expect(tracker.connect(manufacturer).updateStatus(""))
        .to.be.revertedWith("Status cannot be empty");
    });
  });

  describe("getHistory and getRewardBalance", function () {
    it("Should return empty history initially", async function () {
      const history = await tracker.getHistory();
      expect(history.length).to.equal(0);
    });

    it("Should return zero reward initially", async function () {
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(0);
    });
  });

  // Integration Tests
  describe("Full workflow", function () {
    it("Should handle multiple updates from different roles", async function () {
      await tracker.connect(manufacturer).updateStatus("Packaged");
      await tracker.connect(distributor).updateStatus("Dispatched");
      await tracker.connect(retailer).updateStatus("Delivered");

      const history = await tracker.getHistory();
      expect(history.length).to.equal(3);
      expect(history[0]).to.equal("Packaged");
      expect(history[1]).to.equal("Dispatched");
      expect(history[2]).to.equal("Delivered");

      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(10);
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(10);
      expect(await tracker.getRewardBalance(retailer.address)).to.equal(10);
    });

    it("Should emit StatusUpdated event on update", async function () {
      await expect(tracker.connect(manufacturer).updateStatus("Packaged"))
        .to.emit(tracker, "StatusUpdated")
        .withArgs(manufacturer.address, "Packaged");
    });
  });
});