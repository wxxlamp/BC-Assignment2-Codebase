const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Influencer Reputation Platform", function () {
  let FanToken, fanToken;
  let InfluencerNFT, influencerNFT;
  let owner, creator, fan;
  
  // 模拟的 IPFS Metadata URL
  const SAMPLE_URI = "ipfs://QmYourMetadataHash";

  beforeEach(async function () {
    [owner, creator, fan] = await ethers.getSigners();

    // 1. 部署 FanToken
    FanToken = await ethers.getContractFactory("FanToken");
    fanToken = await FanToken.deploy();
    await fanToken.waitForDeployment();

    // 2. 部署 InfluencerNFT
    InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
    influencerNFT = await InfluencerNFT.deploy(fanToken.target);
    await influencerNFT.waitForDeployment();

    // 3. 给粉丝发一点 FanToken 用来打赏
    await fanToken.mint(fan.address, ethers.parseEther("1000"));
  });

  describe("Registration", function () {
    it("Should allow a creator to register and mint NFT", async function () {
      await expect(influencerNFT.connect(creator).registerCreator(SAMPLE_URI))
        .to.emit(influencerNFT, "CreatorRegistered");
      
      expect(await influencerNFT.balanceOf(creator.address)).to.equal(1);
      expect(await influencerNFT.getCreatorScore(creator.address)).to.equal(0);
      expect(await influencerNFT.getCreatorTier(creator.address)).to.equal("Bronze");
    });

    it("Should prevent double registration", async function () {
      await influencerNFT.connect(creator).registerCreator(SAMPLE_URI);
      await expect(
        influencerNFT.connect(creator).registerCreator(SAMPLE_URI)
      ).to.be.revertedWith("Creator already registered");
    });
  });

  describe("Influence & Tiers", function () {
    beforeEach(async function () {
      // 注册创作者
      await influencerNFT.connect(creator).registerCreator(SAMPLE_URI);
      // 粉丝授权合约扣款 FanToken
      await fanToken.connect(fan).approve(influencerNFT.target, ethers.MaxUint256);
    });

    it("Should increase score when fan boosts", async function () {
      const boostAmount = 50n; // 50 points
      
      await expect(influencerNFT.connect(fan).boostCreator(creator.address, boostAmount))
        .to.emit(influencerNFT, "InfluenceUpdated")
        .withArgs(creator.address, 1, boostAmount, "Bronze"); // TokenId=1, Score=50, Tier=Bronze

      expect(await influencerNFT.getCreatorScore(creator.address)).to.equal(50);
    });

    it("Should upgrade to Silver Tier at 100 points", async function () {
      // Boost 100 points
      await influencerNFT.connect(fan).boostCreator(creator.address, 100n);
      
      expect(await influencerNFT.getCreatorScore(creator.address)).to.equal(100);
      expect(await influencerNFT.getCreatorTier(creator.address)).to.equal("Silver");
    });

    it("Should upgrade to Gold Tier at 500 points", async function () {
      // Boost 500 points
      await influencerNFT.connect(fan).boostCreator(creator.address, 500n);

      expect(await influencerNFT.getCreatorScore(creator.address)).to.equal(500);
      expect(await influencerNFT.getCreatorTier(creator.address)).to.equal("Gold");
    });

    it("Should allow admin to update score manually", async function () {
      await influencerNFT.connect(owner).updateScore(creator.address, 200n);
      expect(await influencerNFT.getCreatorScore(creator.address)).to.equal(200);
      expect(await influencerNFT.getCreatorTier(creator.address)).to.equal("Silver");
    });
  });
});
