const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Influencer Reputation Platform", function () {
  let fanToken, influencerNFT, reputationManager;
  let owner, creator1, creator2, fan1, oracle;

  beforeEach(async function () {
    [owner, creator1, creator2, fan1, oracle] = await ethers.getSigners();

    // Deploy contracts
    const FanToken = await ethers.getContractFactory("FanToken");
    fanToken = await FanToken.deploy();
    
    const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
    influencerNFT = await InfluencerNFT.deploy();
    
    const ReputationManager = await ethers.getContractFactory("ReputationManager");
    reputationManager = await ReputationManager.deploy(influencerNFT.address);

    // Set up contract relationships
    await influencerNFT.setReputationManager(reputationManager.address);
    await reputationManager.setFanToken(fanToken.address);
    await fanToken.setReputationManager(reputationManager.address);
    await reputationManager.setOracle(oracle.address, true);
  });

  describe("Creator Registration", function () {
    it("Should register a new creator and mint NFT", async function () {
      await influencerNFT.connect(creator1).registerCreator(
        "Alice",
        "Art",
        "ipfs://QmTestMetadata1"
      );

      const tokenId = await influencerNFT.creatorTokenId(creator1.address);
      expect(tokenId).to.equal(1);

      const creatorInfo = await influencerNFT.getCreatorInfo(creator1.address);
      expect(creatorInfo.name).to.equal("Alice");
      expect(creatorInfo.tier).to.equal("Bronze");
    });
  });

  describe("Reputation System", function () {
    beforeEach(async function () {
      await influencerNFT.connect(creator1).registerCreator("Alice", "Art", "ipfs://QmTest1");
      await influencerNFT.connect(creator2).registerCreator("Bob", "Music", "ipfs://QmTest2");
    });

    it("Should update influence score through oracle", async function () {
      await reputationManager.connect(oracle).recordLike(creator1.address);
      
      const creatorInfo = await influencerNFT.getCreatorInfo(creator1.address);
      expect(creatorInfo.influenceScore).to.equal(1);
    });

    it("Should upgrade tier when score reaches threshold", async function () {
      // Add enough points to upgrade to Silver tier
      for (let i = 0; i < 100; i++) {
        await reputationManager.connect(oracle).recordLike(creator1.address);
      }
      
      const creatorInfo = await influencerNFT.getCreatorInfo(creator1.address);
      expect(creatorInfo.tier).to.equal("Silver");
    });
  });

  describe("Fan Token Integration", function () {
    beforeEach(async function () {
      await influencerNFT.connect(creator1).registerCreator("Alice", "Art", "ipfs://QmTest1");
      
      // Allocate tokens to fan
      await fanToken.transfer(fan1.address, ethers.utils.parseEther("1000"));
    });

    it("Should allow fans to boost influence with tokens", async function () {
      // Fan approves token usage
      await fanToken.connect(fan1).approve(reputationManager.address, ethers.utils.parseEther("100"));
      
      // Boost influence
      await reputationManager.connect(fan1).boostInfluence(
        creator1.address, 
        ethers.utils.parseEther("50")
      );

      const creatorInfo = await influencerNFT.getCreatorInfo(creator1.address);
      expect(creatorInfo.influenceScore).to.equal(50);
    });
  });
});