import { expect } from "chai";
import { ethers } from "hardhat";

describe("ReputationManager - Reputation System Integration Tests", function () {
  let reputationManager: any;
  let influencerNFT: any;
  let fanToken: any;
  let owner: any;
  let creator1: any;
  let creator2: any;
  let fan1: any;
  let fan2: any;
  let oracle: any;

  const POINTS_PER_LIKE = 1;
  const POINTS_PER_SHARE = 5;
  const POINTS_PER_DONATION = 10;
  const POINTS_PER_FAN_BOOST = 50;
  const TOKENS_PER_BOOST = ethers.utils.parseEther("10");

  beforeEach(async function () {
    [owner, creator1, creator2, fan1, fan2, oracle] = await ethers.getSigners();

    // Deploy FanToken
    const FanTokenFactory = await ethers.getContractFactory("FanToken");
    fanToken = await FanTokenFactory.deploy();
    await fanToken.deployed();

    // Deploy InfluencerNFT
    const InfluencerNFTFactory = await ethers.getContractFactory("InfluencerNFT");
    influencerNFT = await InfluencerNFTFactory.deploy();
    await influencerNFT.deployed();

    // Deploy ReputationManager
    const ReputationManagerFactory = await ethers.getContractFactory("ReputationManager");
    reputationManager = await ReputationManagerFactory.deploy(
      influencerNFT.address,
      fanToken.address
    );
    await reputationManager.deployed();

    // Setup: Transfer NFT ownership to ReputationManager
    await influencerNFT.transferOwnership(reputationManager.address);

    // Setup: Authorize ReputationManager as FanToken spender
    await fanToken.addAuthorizedSpender(reputationManager.address);

    // Mint creator NFTs
    await influencerNFT.connect(creator1).mintCreatorNFT(
      "CryptoGamer",
      "Gaming",
      "ipfs://metadata1"
    );

    // Transfer tokens to fans for testing
    await fanToken.transfer(fan1.address, ethers.utils.parseEther("1000"));
    await fanToken.transfer(fan2.address, ethers.utils.parseEther("1000"));
  });

  describe("Deployment", function () {
    it("should set correct contract addresses", async function () {
      expect(await reputationManager.influencerNFT()).to.equal(influencerNFT.address);
      expect(await reputationManager.fanToken()).to.equal(fanToken.address);
    });

    it("should set correct point constants", async function () {
      expect(await reputationManager.POINTS_PER_LIKE()).to.equal(POINTS_PER_LIKE);
      expect(await reputationManager.POINTS_PER_SHARE()).to.equal(POINTS_PER_SHARE);
      expect(await reputationManager.POINTS_PER_DONATION()).to.equal(POINTS_PER_DONATION);
      expect(await reputationManager.POINTS_PER_FAN_BOOST()).to.equal(POINTS_PER_FAN_BOOST);
    });

    it("should set deployer as owner", async function () {
      expect(await reputationManager.owner()).to.equal(owner.address);
    });

    it("should reject deployment with zero NFT address", async function () {
      const ReputationManagerFactory = await ethers.getContractFactory("ReputationManager");
      
      await expect(
        ReputationManagerFactory.deploy(ethers.constants.AddressZero, fanToken.address)
      ).to.be.revertedWith("Invalid NFT address");
    });

    it("should reject deployment with zero token address", async function () {
      const ReputationManagerFactory = await ethers.getContractFactory("ReputationManager");
      
      await expect(
        ReputationManagerFactory.deploy(influencerNFT.address, ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid token address");
    });
  });

  describe("Oracle Authorization", function () {
    it("should allow owner to authorize oracle", async function () {
      await reputationManager.authorizeOracle(oracle.address);
      expect(await reputationManager.authorizedOracles(oracle.address)).to.be.true;
    });

    it("should emit OracleAuthorized event", async function () {
      await expect(reputationManager.authorizeOracle(oracle.address))
        .to.emit(reputationManager, "OracleAuthorized")
        .withArgs(oracle.address);
    });

    it("should allow owner to revoke oracle", async function () {
      await reputationManager.authorizeOracle(oracle.address);
      await reputationManager.revokeOracle(oracle.address);
      
      expect(await reputationManager.authorizedOracles(oracle.address)).to.be.false;
    });

    it("should emit OracleRevoked event", async function () {
      await reputationManager.authorizeOracle(oracle.address);
      
      await expect(reputationManager.revokeOracle(oracle.address))
        .to.emit(reputationManager, "OracleRevoked")
        .withArgs(oracle.address);
    });

    it("should reject zero address oracle", async function () {
      await expect(
        reputationManager.authorizeOracle(ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid oracle address");
    });

    it("should reject non-owner authorization", async function () {
      await expect(
        reputationManager.connect(fan1).authorizeOracle(oracle.address)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });

    it("should reject non-owner revocation", async function () {
      await reputationManager.authorizeOracle(oracle.address);
      
      await expect(
        reputationManager.connect(fan1).revokeOracle(oracle.address)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });
  });

  describe("Recording Likes", function () {
    it("should allow oracle to record like", async function () {
      await reputationManager.authorizeOracle(oracle.address);
      await reputationManager.connect(oracle).recordLike(creator1.address);

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_LIKE);
    });

    it("should allow owner to record like without oracle authorization", async function () {
      await reputationManager.recordLike(creator1.address);

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_LIKE);
    });

    it("should emit ActionRecorded event", async function () {
      await expect(reputationManager.recordLike(creator1.address))
        .to.emit(reputationManager, "ActionRecorded")
        .withArgs(creator1.address, "like", POINTS_PER_LIKE);
    });

    it("should accumulate likes correctly", async function () {
      await reputationManager.recordLike(creator1.address);
      await reputationManager.recordLike(creator1.address);
      await reputationManager.recordLike(creator1.address);

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_LIKE * 3);
    });

    it("should reject like from unauthorized address", async function () {
      await expect(
        reputationManager.connect(fan1).recordLike(creator1.address)
      ).to.be.revertedWith("Not authorized oracle");
    });

    it("should reject like for non-existent creator", async function () {
      await expect(
        reputationManager.recordLike(fan1.address)
      ).to.be.revertedWith("Creator not registered");
    });
  });

  describe("Recording Shares", function () {
    it("should record share with correct points", async function () {
      await reputationManager.recordShare(creator1.address);

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_SHARE);
    });

    it("should emit ActionRecorded event for share", async function () {
      await expect(reputationManager.recordShare(creator1.address))
        .to.emit(reputationManager, "ActionRecorded")
        .withArgs(creator1.address, "share", POINTS_PER_SHARE);
    });

    it("should accumulate shares correctly", async function () {
      await reputationManager.recordShare(creator1.address);
      await reputationManager.recordShare(creator1.address);

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_SHARE * 2);
    });

    it("should reject share from unauthorized address", async function () {
      await expect(
        reputationManager.connect(fan1).recordShare(creator1.address)
      ).to.be.revertedWith("Not authorized oracle");
    });
  });

  describe("Recording Donations", function () {
    it("should record donation with correct points", async function () {
      await reputationManager.recordDonation(creator1.address);

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_DONATION);
    });

    it("should emit ActionRecorded event for donation", async function () {
      await expect(reputationManager.recordDonation(creator1.address))
        .to.emit(reputationManager, "ActionRecorded")
        .withArgs(creator1.address, "donation", POINTS_PER_DONATION);
    });

    it("should accumulate donations correctly", async function () {
      await reputationManager.recordDonation(creator1.address);
      await reputationManager.recordDonation(creator1.address);

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_DONATION * 2);
    });

    it("should reject donation from unauthorized address", async function () {
      await expect(
        reputationManager.connect(fan1).recordDonation(creator1.address)
      ).to.be.revertedWith("Not authorized oracle");
    });
  });

  describe("Fan Boosting with Tokens", function () {
    beforeEach(async function () {
      // Approve ReputationManager to spend tokens
      await fanToken.connect(fan1).approve(
        reputationManager.address,
        TOKENS_PER_BOOST
      );
    });

    it("should allow fan to boost creator with tokens", async function () {
      await reputationManager.connect(fan1).boostWithTokens(
        creator1.address,
        TOKENS_PER_BOOST
      );

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_FAN_BOOST);
    });

    it("should burn tokens when boosting", async function () {
      const initialBalance = await fanToken.balanceOf(fan1.address);
      
      await reputationManager.connect(fan1).boostWithTokens(
        creator1.address,
        TOKENS_PER_BOOST
      );

      const finalBalance = await fanToken.balanceOf(fan1.address);
      expect(initialBalance.sub(finalBalance)).to.equal(TOKENS_PER_BOOST);
    });

    it("should emit FanBoosted event", async function () {
      await expect(
        reputationManager.connect(fan1).boostWithTokens(
          creator1.address,
          TOKENS_PER_BOOST
        )
      )
        .to.emit(reputationManager, "FanBoosted")
        .withArgs(fan1.address, creator1.address, TOKENS_PER_BOOST, POINTS_PER_FAN_BOOST);
    });

    it("should allow multiple boosts", async function () {
      await fanToken.connect(fan1).approve(
        reputationManager.address,
        TOKENS_PER_BOOST.mul(3)
      );

      await reputationManager.connect(fan1).boostWithTokens(
        creator1.address,
        TOKENS_PER_BOOST
      );

      await reputationManager.connect(fan1).boostWithTokens(
        creator1.address,
        TOKENS_PER_BOOST
      );

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(POINTS_PER_FAN_BOOST * 2);
    });

    it("should reject boost for non-existent creator", async function () {
      await expect(
        reputationManager.connect(fan1).boostWithTokens(
          fan2.address,
          TOKENS_PER_BOOST
        )
      ).to.be.revertedWith("Creator not registered");
    });

    it("should reject insufficient token boost", async function () {
      const insufficientAmount = ethers.utils.parseEther("5"); // Less than 10 required
      await fanToken.connect(fan1).approve(reputationManager.address, insufficientAmount);
      
      await expect(
        reputationManager.connect(fan1).boostWithTokens(
          creator1.address,
          insufficientAmount
        )
      ).to.be.revertedWith("Insufficient tokens for boost");
    });

    it("should reject boost with insufficient balance even if called", async function () {
      // Transfer most tokens away from fan2
      await fanToken.connect(fan2).transfer(owner.address, ethers.utils.parseEther("995"));
      
      // Fan2 now has only 5 tokens, less than TOKENS_PER_BOOST (10)
      await expect(
        reputationManager.connect(fan2).boostWithTokens(
          creator1.address,
          TOKENS_PER_BOOST
        )
      ).to.be.reverted; // Will fail on insufficient balance
    });

    it("should reject boost with insufficient balance", async function () {
      const largeAmount = ethers.utils.parseEther("10000");
      await fanToken.connect(fan1).approve(reputationManager.address, largeAmount);

      await expect(
        reputationManager.connect(fan1).boostWithTokens(
          creator1.address,
          largeAmount
        )
      ).to.be.reverted; // ERC20: burn amount exceeds balance
    });
  });

  describe("Integration - Tier Upgrades", function () {
    it("should upgrade creator to Silver through actions", async function () {
      // Need 100 points for Silver
      // 10 shares = 50 points, 5 donations = 50 points
      for (let i = 0; i < 10; i++) {
        await reputationManager.recordShare(creator1.address);
      }
      for (let i = 0; i < 5; i++) {
        await reputationManager.recordDonation(creator1.address);
      }

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.tier).to.equal("Silver");
      expect(profile.influenceScore).to.equal(100);
    });

    it("should upgrade creator to Gold through fan boosts", async function () {
      // Need 500 points for Gold
      // 10 boosts = 500 points
      const totalTokens = TOKENS_PER_BOOST.mul(10);
      await fanToken.connect(fan1).approve(reputationManager.address, totalTokens);

      for (let i = 0; i < 10; i++) {
        await reputationManager.connect(fan1).boostWithTokens(
          creator1.address,
          TOKENS_PER_BOOST
        );
      }

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.tier).to.equal("Gold");
      expect(profile.influenceScore).to.equal(500);
    });

    it("should handle mixed action types for tier upgrade", async function () {
      // Combine different actions: 20 likes + 10 shares + 5 donations + 6 boosts
      // = 20 + 50 + 50 + 300 = 420 points (Silver)
      
      for (let i = 0; i < 20; i++) {
        await reputationManager.recordLike(creator1.address);
      }
      for (let i = 0; i < 10; i++) {
        await reputationManager.recordShare(creator1.address);
      }
      for (let i = 0; i < 5; i++) {
        await reputationManager.recordDonation(creator1.address);
      }

      const totalTokens = TOKENS_PER_BOOST.mul(6);
      await fanToken.connect(fan1).approve(reputationManager.address, totalTokens);
      for (let i = 0; i < 6; i++) {
        await reputationManager.connect(fan1).boostWithTokens(
          creator1.address,
          TOKENS_PER_BOOST
        );
      }

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.tier).to.equal("Silver");
      expect(profile.influenceScore).to.equal(420);
    });
  });

  describe("Multiple Creators", function () {
    beforeEach(async function () {
      await influencerNFT.connect(creator2).mintCreatorNFT(
        "MusicStar",
        "Music",
        "ipfs://metadata2"
      );
    });

    it("should track scores independently for multiple creators", async function () {
      await reputationManager.recordLike(creator1.address);
      await reputationManager.recordShare(creator2.address);

      const profile1 = await influencerNFT.creators(creator1.address);
      const profile2 = await influencerNFT.creators(creator2.address);

      expect(profile1.influenceScore).to.equal(POINTS_PER_LIKE);
      expect(profile2.influenceScore).to.equal(POINTS_PER_SHARE);
    });

    it("should allow fans to boost different creators", async function () {
      await fanToken.connect(fan1).approve(
        reputationManager.address,
        TOKENS_PER_BOOST.mul(2)
      );

      await reputationManager.connect(fan1).boostWithTokens(
        creator1.address,
        TOKENS_PER_BOOST
      );

      await reputationManager.connect(fan1).boostWithTokens(
        creator2.address,
        TOKENS_PER_BOOST
      );

      const profile1 = await influencerNFT.creators(creator1.address);
      const profile2 = await influencerNFT.creators(creator2.address);

      expect(profile1.influenceScore).to.equal(POINTS_PER_FAN_BOOST);
      expect(profile2.influenceScore).to.equal(POINTS_PER_FAN_BOOST);
    });
  });

  describe("Edge Cases and Stress Tests", function () {
    it("should handle large score accumulation", async function () {
      // Accumulate 1000 points through donations
      for (let i = 0; i < 100; i++) {
        await reputationManager.recordDonation(creator1.address);
      }

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(1000);
      expect(profile.tier).to.equal("Gold");
    });

    it("should handle rapid consecutive boosts", async function () {
      const totalTokens = TOKENS_PER_BOOST.mul(5);
      await fanToken.connect(fan1).approve(reputationManager.address, totalTokens);

      for (let i = 0; i < 5; i++) {
        await reputationManager.connect(fan1).boostWithTokens(
          creator1.address,
          TOKENS_PER_BOOST
        );
      }

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(250);
    });

    it("should handle boosts from multiple fans", async function () {
      await fanToken.connect(fan1).approve(reputationManager.address, TOKENS_PER_BOOST);
      await fanToken.connect(fan2).approve(reputationManager.address, TOKENS_PER_BOOST);

      await reputationManager.connect(fan1).boostWithTokens(
        creator1.address,
        TOKENS_PER_BOOST
      );

      await reputationManager.connect(fan2).boostWithTokens(
        creator1.address,
        TOKENS_PER_BOOST
      );

      const profile = await influencerNFT.creators(creator1.address);
      expect(profile.influenceScore).to.equal(100);
    });
  });
});
