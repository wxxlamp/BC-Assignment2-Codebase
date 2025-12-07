const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Ass2 Integration", function () {
  let owner, updater, alice, bob;
  let fanToken, rep, nft;

  beforeEach(async () => {
    [owner, updater, alice, bob] = await ethers.getSigners();

    const FanToken = await ethers.getContractFactory("FanToken");
    fanToken = await FanToken.deploy();

    const ReputationManager = await ethers.getContractFactory("ReputationManager");
    rep = await ReputationManager.deploy(await fanToken.getAddress());
    await rep.setUpdater(updater.address, true);

    const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
    nft = await InfluencerNFT.deploy(await rep.getAddress());
  });

  it("creator registers then gains influence, NFT tier reflects correctly", async () => {
    await nft.connect(alice).registerCreator("Alice","Gaming","ipfs://a","ipfs://m");
    await rep.connect(updater).updateScore(alice.address, 120, "LIKES");

    expect(await nft.getScore(alice.address)).to.equal(120n);
    expect(await nft.getTier(alice.address)).to.equal(1); // Silver
  });
});
