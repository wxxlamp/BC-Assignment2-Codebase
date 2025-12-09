const { expect } = require("chai");
const { ethers } = require("hardhat");
const { time } = require("@nomicfoundation/hardhat-network-helpers");

describe("Assignment 1 - Comprehensive Smart Contract Test Suite", function () {
  // Test variables for all contracts
  let supplyChainTracker, energyCreditTrading, daoGovernance, multiSigEscrow;
  let owner, user1, user2, user3, manufacturer, distributor, retailer, buyer, seller, mediator;

  describe("📦 SupplyChainTracker Contract Tests", function () {
    beforeEach(async function () {
      [owner, manufacturer, distributor, retailer, user1] = await ethers.getSigners();

      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      supplyChainTracker = await SupplyChainTracker.deploy(
        manufacturer.address,
        distributor.address,
        retailer.address
      );
    });

    it("✅ Should deploy with correct initial setup", async function () {
      expect(await supplyChainTracker.name()).to.equal("SupplyChainToken");
      expect(await supplyChainTracker.symbol()).to.equal("SCT");
      
      // Check initial authorization
      expect(await supplyChainTracker.authorizedParticipants(manufacturer.address)).to.be.true;
      expect(await supplyChainTracker.authorizedParticipants(distributor.address)).to.be.true;
      expect(await supplyChainTracker.authorizedParticipants(retailer.address)).to.be.true;
    });

    it("✅ Should allow authorized participants to update status", async function () {
      await expect(supplyChainTracker.connect(manufacturer).updateStatus("Manufactured"))
        .to.emit(supplyChainTracker, "StatusUpdated")
        .withArgs(manufacturer.address, 0, "Manufactured", await time.latest(), ethers.utils.parseEther("100"));
    });

    it("❌ Should NOT allow unauthorized users to update status", async function () {
      await expect(
        supplyChainTracker.connect(user1).updateStatus("Test Status")
      ).to.be.revertedWith("SupplyChainTracker: Caller is not authorized");
    });

    it("✅ Should accumulate rewards correctly", async function () {
      // Fund reward pool first
      await supplyChainTracker.connect(owner).fundRewardPool(ethers.utils.parseEther("1000"));
      
      await supplyChainTracker.connect(manufacturer).updateStatus("Manufactured");
      await supplyChainTracker.connect(distributor).updateStatus("Shipped");
      
      const manufacturerRewards = await supplyChainTracker.getRewardBalance(manufacturer.address);
      const distributorRewards = await supplyChainTracker.getRewardBalance(distributor.address);
      
      expect(manufacturerRewards).to.equal(ethers.utils.parseEther("100"));
      expect(distributorRewards).to.equal(ethers.utils.parseEther("100"));
    });

    it("✅ Should allow claiming rewards", async function () {
      // Fund and update status to generate rewards
      await supplyChainTracker.connect(owner).fundRewardPool(ethers.utils.parseEther("1000"));
      await supplyChainTracker.connect(manufacturer).updateStatus("Manufactured");
      
      const initialBalance = await supplyChainTracker.balanceOf(manufacturer.address);
      
      await expect(supplyChainTracker.connect(manufacturer).claimRewards())
        .to.emit(supplyChainTracker, "RewardClaimed")
        .withArgs(manufacturer.address, ethers.utils.parseEther("100"));
      
      const finalBalance = await supplyChainTracker.balanceOf(manufacturer.address);
      expect(finalBalance.sub(initialBalance)).to.equal(ethers.utils.parseEther("100"));
    });

    it("❌ Should NOT allow empty status updates", async function () {
      await expect(
        supplyChainTracker.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("SupplyChainTracker: Status cannot be empty");
    });
  });

  describe("⚡ EnergyCreditTrading Contract Tests", function () {
    beforeEach(async function () {
      [owner, user1, user2, producer1] = await ethers.getSigners();

      const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
      energyCreditTrading = await EnergyCreditTrading.deploy(ethers.utils.parseEther("0.001")); // 0.001 ETH per credit
      
      // Register a producer
      await energyCreditTrading.connect(owner).registerProducer(producer1.address);
    });

    it("✅ Should deploy with correct initial price", async function () {
      const price = await energyCreditTrading.creditPrice();
      expect(price).to.equal(ethers.utils.parseEther("0.001"));
    });

    it("✅ Should allow registered producers to mint credits", async function () {
      await expect(energyCreditTrading.connect(producer1).mintCredits(1000))
        .to.emit(energyCreditTrading, "CreditsMinted")
        .withArgs(producer1.address, 1000);
      
      expect(await energyCreditTrading.balanceOf(producer1.address)).to.equal(1000);
    });

    it("❌ Should NOT allow unregistered users to mint credits", async function () {
      await expect(
        energyCreditTrading.connect(user1).mintCredits(1000)
      ).to.be.revertedWith("EnergyCredit: Caller is not a registered producer");
    });

    it("✅ Should allow buying credits with correct payment", async function () {
      // Fund contract first
      await energyCreditTrading.connect(owner).fundContract(500);
      
      const cost = await energyCreditTrading.calculateCost(100);
      await energyCreditTrading.connect(user1).buyCredits(100, { value: cost });
      
      expect(await energyCreditTrading.balanceOf(user1.address)).to.equal(100);
    });

    it("❌ Should NOT allow buying with insufficient payment", async function () {
      await energyCreditTrading.connect(owner).fundContract(500);
      
      await expect(
        energyCreditTrading.connect(user1).buyCredits(100, { value: ethers.utils.parseEther("0.05") }) // Too little
      ).to.be.revertedWith("EnergyCredit: Insufficient Ether sent");
    });

    it("✅ Should allow redeeming credits", async function () {
      await energyCreditTrading.connect(producer1).mintCredits(1000);
      
      const initialSupply = await energyCreditTrading.totalSupply();
      await energyCreditTrading.connect(producer1).redeemCredits(100);
      
      expect(await energyCreditTrading.totalSupply()).to.equal(initialSupply.sub(100));
      expect(await energyCreditTrading.totalRedeemed()).to.equal(100);
    });
  });

  describe("🏛️ DAOTreasury Contract Tests", function () {
    beforeEach(async function () {
      [owner, user1, user2, user3] = await ethers.getSigners();

      const DAOTreasury = await ethers.getContractFactory("DAOTreasury");
      daoGovernance = await DAOTreasury.deploy(
        [user1.address, user2.address, user3.address],
        [ethers.utils.parseEther("1000"), ethers.utils.parseEther("2000"), ethers.utils.parseEther("3000")]
      );
    });

    it("✅ Should deploy with correct token distribution", async function () {
      expect(await daoGovernance.balanceOf(user1.address)).to.equal(ethers.utils.parseEther("1000"));
      expect(await daoGovernance.balanceOf(user2.address)).to.equal(ethers.utils.parseEther("2000"));
      expect(await daoGovernance.balanceOf(user3.address)).to.equal(ethers.utils.parseEther("3000"));
    });

    it("✅ Should accept ETH deposits", async function () {
      const depositAmount = ethers.utils.parseEther("1.0");
      await owner.sendTransaction({
        to: daoGovernance.address,
        value: depositAmount
      });
      
      const treasuryInfo = await daoGovernance.getTreasuryInfo();
      expect(treasuryInfo.balance).to.equal(depositAmount);
      expect(treasuryInfo.totalReceived).to.equal(depositAmount);
    });

    it("✅ Should allow token holders to create proposals", async function () {
      // First fund the treasury
      await owner.sendTransaction({
        to: daoGovernance.address,
        value: ethers.utils.parseEther("5.0")
      });
      
      await expect(daoGovernance.connect(user1).proposeTransfer(
        user2.address,
        ethers.utils.parseEther("1.0"),
        "Funding for project development"
      )).to.emit(daoGovernance, "ProposalCreated");
    });

    it("❌ Should NOT allow non-token holders to create proposals", async function () {
      await expect(
        daoGovernance.connect(owner).proposeTransfer(user2.address, ethers.utils.parseEther("1.0"), "Test")
      ).to.be.revertedWith("DAOTreasury: Caller has no voting tokens");
    });

    it("✅ Should allow voting on proposals", async function () {
      // Fund and create proposal
      await owner.sendTransaction({ to: daoGovernance.address, value: ethers.utils.parseEther("5.0") });
      await daoGovernance.connect(user1).proposeTransfer(user2.address, ethers.utils.parseEther("1.0"), "Test");
      
      await expect(daoGovernance.connect(user1).vote(0, true))
        .to.emit(daoGovernance, "VoteCast")
        .withArgs(0, user1.address, true, ethers.utils.parseEther("1000"));
    });

    it("✅ Should execute successful proposals", async function () {
      // Fund treasury
      await owner.sendTransaction({ to: daoGovernance.address, value: ethers.utils.parseEther("5.0") });
      
      // Create proposal
      await daoGovernance.connect(user1).proposeTransfer(user2.address, ethers.utils.parseEther("1.0"), "Test");
      
      // Vote with enough tokens to reach quorum
      await daoGovernance.connect(user1).vote(0, true);
      await daoGovernance.connect(user2).vote(0, true);
      await daoGovernance.connect(user3).vote(0, true);
      
      // Fast forward time
      await time.increase(8 * 24 * 60 * 60); // 8 days
      
      await expect(daoGovernance.connect(user1).executeTransfer(0))
        .to.emit(daoGovernance, "TransferExecuted")
        .withArgs(0, user2.address, ethers.utils.parseEther("1.0"));
    });
  });

  describe("🔐 MultiSignatureEscrow Contract Tests", function () {
    beforeEach(async function () {
      [buyer, seller, mediator, user1] = await ethers.getSigners();

      const MultiSignatureEscrow = await ethers.getContractFactory("MultiSignatureEscrow");
      multiSigEscrow = await MultiSignatureEscrow.deploy(
        buyer.address,
        seller.address,
        mediator.address
      );
    });

    it("✅ Should deploy with correct participant addresses", async function () {
      expect(await multiSigEscrow.buyer()).to.equal(buyer.address);
      expect(await multiSigEscrow.seller()).to.equal(seller.address);
      expect(await multiSigEscrow.mediator()).to.equal(mediator.address);
    });

    it("✅ Should accept deposit from buyer", async function () {
      const depositAmount = ethers.utils.parseEther("1.0");
      await expect(multiSigEscrow.connect(buyer).deposit({ value: depositAmount }))
        .to.emit(multiSigEscrow, "DepositReceived")
        .withArgs(buyer.address, depositAmount);
      
      expect(await multiSigEscrow.getBalance()).to.equal(depositAmount);
    });

    it("❌ Should NOT accept deposit from non-buyer", async function () {
      await expect(
        multiSigEscrow.connect(seller).deposit({ value: ethers.utils.parseEther("1.0") })
      ).to.be.revertedWith("MultiSignatureEscrow: Caller is not buyer");
    });

    it("✅ Should allow participants to approve release", async function () {
      // First make deposit
      await multiSigEscrow.connect(buyer).deposit({ value: ethers.utils.parseEther("1.0") });
      
      await expect(multiSigEscrow.connect(buyer).approveRelease())
        .to.emit(multiSigEscrow, "ApprovalGiven")
        .withArgs(buyer.address);
      
      await expect(multiSigEscrow.connect(seller).approveRelease())
        .to.emit(multiSigEscrow, "ApprovalGiven")
        .withArgs(seller.address);
      
      // Should auto-finalize after 2 approvals
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("✅ Should allow escrow cancellation with buyer+mediator agreement", async function () {
      await multiSigEscrow.connect(buyer).deposit({ value: ethers.utils.parseEther("1.0") });
      
      // Mediator approves first
      await multiSigEscrow.connect(mediator).approveRelease();
      
      // Buyer cancels (with mediator approval)
      await expect(multiSigEscrow.connect(buyer).cancelEscrow())
        .to.emit(multiSigEscrow, "EscrowCancelled")
        .withArgs(buyer.address);
    });

    it("❌ Should NOT allow direct ETH transfers", async function () {
      await expect(
        buyer.sendTransaction({ to: multiSigEscrow.address, value: ethers.utils.parseEther("1.0") })
      ).to.be.revertedWith("MultiSignatureEscrow: Use deposit() function");
    });
  });

  describe("🔗 Integration Tests", function () {
    it("Should demonstrate complete supply chain workflow", async function () {
      [owner, manufacturer, distributor, retailer, customer] = await ethers.getSigners();
      
      // Deploy supply chain
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      const supplyChain = await SupplyChainTracker.deploy(
        manufacturer.address,
        distributor.address,
        retailer.address
      );
      
      // Fund reward pool
      await supplyChain.connect(owner).fundRewardPool(ethers.utils.parseEther("5000"));
      
      // Complete supply chain workflow
      await supplyChain.connect(manufacturer).updateStatus("Products Manufactured");
      await supplyChain.connect(distributor).updateStatus("Shipped to Distribution Center");
      await supplyChain.connect(retailer).updateStatus("Delivered to Store");
      await supplyChain.connect(retailer).updateStatus("Available for Purchase");
      
      // Claim rewards
      await supplyChain.connect(manufacturer).claimRewards();
      await supplyChain.connect(distributor).claimRewards();
      await supplyChain.connect(retailer).claimRewards();
      
      // Verify final state
      expect(await supplyChain.getHistoryLength()).to.equal(4);
      expect(await supplyChain.balanceOf(manufacturer.address)).to.equal(ethers.utils.parseEther("100"));
    });
  });
});