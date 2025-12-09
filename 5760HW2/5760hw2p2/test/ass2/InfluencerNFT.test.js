const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("InfluencerNFT", function () {
  let owner, alice;
  let fanToken, rep, nft;

  beforeEach(async () => {
    [owner, alice] = await ethers.getSigners();

    const FanToken = await ethers.getContractFactory("FanToken");
    fanToken = await FanToken.deploy();

    const ReputationManager = await ethers.getContractFactory("ReputationManager");
    rep = await ReputationManager.deploy(await fanToken.getAddress());

    const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
    nft = await InfluencerNFT.deploy(await rep.getAddress());
  });

  it("creator can register and mint one NFT", async () => {
    await nft.connect(alice).registerCreator(
      "Alice",
      "Gaming",
      "ipfs://avatar",
      "ipfs://metadata"
    );

    const id = await nft.tokenOfCreator(alice.address);
    expect(id).to.equal(1n);

    const [profile] = await nft.getProfile(alice.address);
    expect(profile.name).to.equal("Alice");
    expect(profile.category).to.equal("Gaming");
  });

  it("same creator cannot register twice", async () => {
    await nft.connect(alice).registerCreator("Alice","Gaming","ipfs://a","ipfs://m");
    await expect(
      nft.connect(alice).registerCreator("Alice2","Art","ipfs://a2","ipfs://m2")
    ).to.be.revertedWith("already registered");
  });
});
