const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let sct, manufacturer, distributor, retailer, outsider;

  beforeEach(async () => {
    const signers = await ethers.getSigners();
    manufacturer = signers[0];
    distributor  = signers[1];
    retailer     = signers[2];
    outsider     = signers[3];

    const SCT = await ethers.getContractFactory("SupplyChainTracker");
    sct = await SCT.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    await sct.waitForDeployment();
  });

  it("initial roles set correctly", async () => {
    expect(await sct.manufacturer()).to.equal(manufacturer.address);
    expect(await sct.distributor()).to.equal(distributor.address);
    expect(await sct.retailer()).to.equal(retailer.address);
  });

  it("authorized actors can update status and get rewards", async () => {
    await expect(sct.connect(manufacturer).updateStatus("Created"))
      .to.emit(sct, "StatusUpdated")
      .withArgs(manufacturer.address, "Created", 10);

    await sct.connect(distributor).updateStatus("Shipped");
    await sct.connect(retailer).updateStatus("Delivered");

    const history = await sct.getHistory();
    expect(history.length).to.equal(3);
    expect(history[0]).to.equal("Created");
    expect(history[1]).to.equal("Shipped");
    expect(history[2]).to.equal("Delivered");

    expect(await sct.getRewardBalance(manufacturer.address)).to.equal(10);
    expect(await sct.getRewardBalance(distributor.address)).to.equal(10);
    expect(await sct.getRewardBalance(retailer.address)).to.equal(10);
  });

  it("unauthorized actor cannot update status", async () => {
    await expect(sct.connect(outsider).updateStatus("Hack"))
      .to.be.revertedWith("Not authorized");
  });

  it("rewards accumulate correctly", async () => {
    await sct.connect(manufacturer).updateStatus("A");
    await sct.connect(manufacturer).updateStatus("B");
    expect(await sct.getRewardBalance(manufacturer.address)).to.equal(20);
  });
});
