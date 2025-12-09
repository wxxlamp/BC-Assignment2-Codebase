const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let SupplyChainTracker, tracker;
  let manufacturer, distributor, retailer, other;

  beforeEach(async function () {
    [manufacturer, distributor, retailer, other] = await ethers.getSigners();
    SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    tracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    await tracker.waitForDeployment();   // FIX: replace deployed()
  });

  it("should initialize roles and initial history", async function () {
    expect(await tracker.manufacturer()).to.equal(manufacturer.address);
    expect(await tracker.distributor()).to.equal(distributor.address);
    expect(await tracker.retailer()).to.equal(retailer.address);

    const history = await tracker.getHistory();
    expect(history.length).to.equal(1);
    expect(history[0]).to.equal("Created");
  });

  it("authorized roles can update status and earn rewards", async function () {
    await expect(tracker.connect(manufacturer).updateStatus("Packaged"))
      .to.emit(tracker, "StatusUpdated")
      .withArgs(manufacturer.address, "Packaged", 1);

    expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(1);

    await tracker.connect(distributor).updateStatus("Shipped");
    expect(await tracker.getRewardBalance(distributor.address)).to.equal(1);

    await tracker.connect(retailer).updateStatus("Delivered");
    expect(await tracker.getRewardBalance(retailer.address)).to.equal(1);

    const history = await tracker.getHistory();
    expect(history).to.deep.equal(["Created", "Packaged", "Shipped", "Delivered"]);
  });

  it("should revert when unauthorized user tries to update status", async function () {
    await expect(tracker.connect(other).updateStatus("Fake"))
      .to.be.revertedWith("Not authorized");
  });

  it("should revert when updating with empty status", async function () {
    await expect(tracker.connect(manufacturer).updateStatus(""))
      .to.be.revertedWith("Status cannot be empty");
  });

  it("manufacturer can change their role", async function () {
    await expect(tracker.connect(manufacturer).changeManufacturer(other.address))
      .to.emit(tracker, "RoleChanged")
      .withArgs("manufacturer", manufacturer.address, other.address);

    expect(await tracker.manufacturer()).to.equal(other.address);

    await expect(tracker.connect(manufacturer).updateStatus("Test"))
      .to.be.revertedWith("Not authorized");

    await tracker.connect(other).updateStatus("NewStatus");
    expect(await tracker.getRewardBalance(other.address)).to.equal(1);
  });

  it("distributor can change their role", async function () {
    await expect(tracker.connect(distributor).changeDistributor(other.address))
      .to.emit(tracker, "RoleChanged")
      .withArgs("distributor", distributor.address, other.address);

    expect(await tracker.distributor()).to.equal(other.address);
  });

  it("retailer can change their role", async function () {
    await expect(tracker.connect(retailer).changeRetailer(other.address))
      .to.emit(tracker, "RoleChanged")
      .withArgs("retailer", retailer.address, other.address);

    expect(await tracker.retailer()).to.equal(other.address);
  });

  it("should revert role change if not called by correct role", async function () {
    await expect(tracker.connect(other).changeManufacturer(other.address))
      .to.be.revertedWith("Only manufacturer can change");

    await expect(tracker.connect(other).changeDistributor(other.address))
      .to.be.revertedWith("Only distributor can change");

    await expect(tracker.connect(other).changeRetailer(other.address))
      .to.be.revertedWith("Only retailer can change");
  });

  it("should revert role change if new address is zero", async function () {
    await expect(tracker.connect(manufacturer).changeManufacturer(ethers.ZeroAddress))
      .to.be.revertedWith("Zero address");

    await expect(tracker.connect(distributor).changeDistributor(ethers.ZeroAddress))
      .to.be.revertedWith("Zero address");

    await expect(tracker.connect(retailer).changeRetailer(ethers.ZeroAddress))
      .to.be.revertedWith("Zero address");
  });
});
