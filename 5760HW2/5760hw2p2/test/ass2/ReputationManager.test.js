const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("ReputationManager", function () {
  let owner, updater, alice, bob;
  let fanToken, rep;

  beforeEach(async () => {
    [owner, updater, alice, bob] = await ethers.getSigners();

    const FanToken = await ethers.getContractFactory("FanToken");
    fanToken = await FanToken.deploy();

    const ReputationManager = await ethers.getContractFactory("ReputationManager");
    rep = await ReputationManager.deploy(await fanToken.getAddress());
  });

  it("only owner can set updater", async () => {
    await rep.setUpdater(updater.address, true);
    expect(await rep.isUpdater(updater.address)).to.equal(true);

  await expect(
    rep.connect(alice).setUpdater(bob.address, true)
  ).to.be.revertedWithCustomError(rep, "OwnableUnauthorizedAccount")
  .withArgs(alice.address);

  });

  it("updater can update score and tier changes", async () => {
    await rep.setUpdater(updater.address, true);

    await rep.connect(updater).updateScore(alice.address, 50, "LIKE");
    expect(await rep.scoreOf(alice.address)).to.equal(50n);
    expect(await rep.tierOf(alice.address)).to.equal(0); // Bronze

    await rep.connect(updater).updateScore(alice.address, 60, "DONATION");
    expect(await rep.scoreOf(alice.address)).to.equal(110n);
    expect(await rep.tierOf(alice.address)).to.equal(1); // Silver

    await rep.connect(updater).updateScore(alice.address, 400, "VIRAL");
    expect(await rep.tierOf(alice.address)).to.equal(2); // Gold
  });

  it("fanToken boost works", async () => {
    await fanToken.mint(bob.address, 200);
    await fanToken.connect(bob).approve(await rep.getAddress(), 200);

    await rep.connect(bob).boostWithFanToken(alice.address, 120);
    expect(await rep.scoreOf(alice.address)).to.equal(120n);
    expect(await rep.tierOf(alice.address)).to.equal(1); // Silver
  });
});
