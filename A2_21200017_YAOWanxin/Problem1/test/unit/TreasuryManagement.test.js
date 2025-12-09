const { expect } = require("chai");
const { ethers } = require("hardhat");
const { time } = require("@nomicfoundation/hardhat-network-helpers");

describe("TreasuryManagement", function () {
  let treasuryManagement;
  let deployer, member1, member2, member3, recipient, unauthorized;
  const VOTING_PERIOD = 5 * 60; // 5 minutes in seconds
  const QUORUM_THRESHOLD = 50; // 50%

  beforeEach(async function () {
    // Get signers
    [deployer, member1, member2, member3, recipient, unauthorized] = await ethers.getSigners();

    // Deploy contract
    const TreasuryManagement = await ethers.getContractFactory("TreasuryManagement");
    treasuryManagement = await TreasuryManagement.deploy();

    // Fund the treasury
    await deployer.sendTransaction({
      to: await treasuryManagement.getAddress(),
      value: ethers.parseEther("10")
    });
  });

  describe("Constructor", function () {
    it("should initialize deployer with voting power", async function () {
      expect(await treasuryManagement.votingPower(deployer.address)).to.equal(1000);
      expect(await treasuryManagement.totalVotingPower()).to.equal(1000);
    });
  });

  describe("proposeTransfer", function () {
    beforeEach(async function () {
      // Give member1 voting power
      await treasuryManagement.updateVotingPower(member1.address, 500);
    });

    it("should create valid proposal", async function () {
      const amount = ethers.parseEther("1");
      const description = "Payment for services";

      await expect(
        treasuryManagement.connect(member1).proposeTransfer(recipient.address, amount, description)
      )
        .to.emit(treasuryManagement, "ProposalCreated")
        .withArgs(0, member1.address, recipient.address, amount, description);

      const proposal = await treasuryManagement.getProposal(0);
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(amount);
      expect(proposal.description).to.equal(description);
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(0);
      expect(proposal.executed).to.be.false;
    });

    it("should reject zero address", async function () {
      const amount = ethers.parseEther("1");
      const description = "Payment for services";

      await expect(
        treasuryManagement.connect(member1).proposeTransfer(ethers.ZeroAddress, amount, description)
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("should reject zero amount", async function () {
      const description = "Payment for services";

      await expect(
        treasuryManagement.connect(member1).proposeTransfer(recipient.address, 0, description)
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("should reject empty description", async function () {
      const amount = ethers.parseEther("1");

      await expect(
        treasuryManagement.connect(member1).proposeTransfer(recipient.address, amount, "")
      ).to.be.revertedWith("Description cannot be empty");
    });

    it("should reject when insufficient treasury funds", async function () {
      const amount = ethers.parseEther("100"); // More than treasury balance
      const description = "Payment for services";

      await expect(
        treasuryManagement.connect(member1).proposeTransfer(recipient.address, amount, description)
      ).to.be.revertedWith("Insufficient treasury funds");
    });

    it("should reject non-member calls", async function () {
      const amount = ethers.parseEther("1");
      const description = "Payment for services";

      await expect(
        treasuryManagement.connect(unauthorized).proposeTransfer(recipient.address, amount, description)
      ).to.be.revertedWith("Only members with voting power can perform this action");
    });
  });

  describe("vote", function () {
    let proposalId;

    beforeEach(async function () {
      // Give voting power to members
      await treasuryManagement.updateVotingPower(member1.address, 500);
      await treasuryManagement.updateVotingPower(member2.address, 300);
      await treasuryManagement.updateVotingPower(member3.address, 200);

      // Create a proposal
      const amount = ethers.parseEther("1");
      const description = "Payment for services";
      const tx = await treasuryManagement.connect(member1).proposeTransfer(recipient.address, amount, description);
      const receipt = await tx.wait();
      proposalId = 0; // First proposal
    });

    it("should allow yes vote", async function () {
      await expect(
        treasuryManagement.connect(member1).vote(proposalId, true)
      )
        .to.emit(treasuryManagement, "VoteCast")
        .withArgs(proposalId, member1.address, true, 500);

      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(500);
      expect(proposal.noVotes).to.equal(0);
    });

    it("should allow no vote", async function () {
      await expect(
        treasuryManagement.connect(member2).vote(proposalId, false)
      )
        .to.emit(treasuryManagement, "VoteCast")
        .withArgs(proposalId, member2.address, false, 300);

      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(300);
    });

    it("should accumulate multiple votes", async function () {
      await treasuryManagement.connect(member1).vote(proposalId, true);
      await treasuryManagement.connect(member2).vote(proposalId, true);
      await treasuryManagement.connect(member3).vote(proposalId, false);

      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(800); // 500 + 300
      expect(proposal.noVotes).to.equal(200);
    });

    it("should reject duplicate votes from same address", async function () {
      await treasuryManagement.connect(member1).vote(proposalId, true);

      await expect(
        treasuryManagement.connect(member1).vote(proposalId, false)
      ).to.be.revertedWith("Already voted on this proposal");
    });

    it("should reject votes after voting period ends", async function () {
      // Fast forward time past voting period
      await time.increase(VOTING_PERIOD + 1);

      await expect(
        treasuryManagement.connect(member1).vote(proposalId, true)
      ).to.be.revertedWith("Voting period has ended");
    });

    it("should reject non-member votes", async function () {
      await expect(
        treasuryManagement.connect(unauthorized).vote(proposalId, true)
      ).to.be.revertedWith("Only members with voting power can perform this action");
    });

    it("should reject invalid proposal ID", async function () {
      await expect(
        treasuryManagement.connect(member1).vote(999, true)
      ).to.be.revertedWith("Invalid proposal ID");
    });
  });

  describe("executeTransfer", function () {
    let proposalId;
    const proposalAmount = ethers.parseEther("1");

    beforeEach(async function () {
      // Give voting power to members
      await treasuryManagement.updateVotingPower(member1.address, 600);
      await treasuryManagement.updateVotingPower(member2.address, 400);

      // Create a proposal
      const description = "Payment for services";
      await treasuryManagement.connect(member1).proposeTransfer(recipient.address, proposalAmount, description);
      proposalId = 0;
    });

    it("should succeed when quorum met", async function () {
      // Vote yes with 600 power (60% of 1000 total)
      await treasuryManagement.connect(member1).vote(proposalId, true);
      await treasuryManagement.connect(member2).vote(proposalId, false);

      // Fast forward past voting period
      await time.increase(VOTING_PERIOD + 1);

      const recipientBalanceBefore = await ethers.provider.getBalance(recipient.address);

      await expect(
        treasuryManagement.executeTransfer(proposalId)
      )
        .to.emit(treasuryManagement, "TransferExecuted")
        .withArgs(proposalId, recipient.address, proposalAmount);

      const recipientBalanceAfter = await ethers.provider.getBalance(recipient.address);
      expect(recipientBalanceAfter - recipientBalanceBefore).to.equal(proposalAmount);

      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.executed).to.be.true;
    });

    it("should fail when quorum not met", async function () {
      // Vote with 400 yes and 600 no (40% yes, below 50% threshold)
      await treasuryManagement.connect(member1).vote(proposalId, false);
      await treasuryManagement.connect(member2).vote(proposalId, true);

      // Fast forward past voting period
      await time.increase(VOTING_PERIOD + 1);

      await expect(
        treasuryManagement.executeTransfer(proposalId)
      ).to.be.revertedWith("Proposal did not pass quorum threshold");
    });

    it("should fail during active voting period", async function () {
      // Vote yes with majority
      await treasuryManagement.connect(member1).vote(proposalId, true);

      // Try to execute before voting period ends
      await expect(
        treasuryManagement.executeTransfer(proposalId)
      ).to.be.revertedWith("Voting period not ended");
    });

    it("should fail if already executed", async function () {
      // Vote and execute
      await treasuryManagement.connect(member1).vote(proposalId, true);
      await treasuryManagement.connect(member2).vote(proposalId, false);
      await time.increase(VOTING_PERIOD + 1);
      await treasuryManagement.executeTransfer(proposalId);

      // Try to execute again
      await expect(
        treasuryManagement.executeTransfer(proposalId)
      ).to.be.revertedWith("Proposal already executed");
    });

    it("should fail with invalid proposal ID", async function () {
      await expect(
        treasuryManagement.executeTransfer(999)
      ).to.be.revertedWith("Invalid proposal ID");
    });
  });

  describe("updateVotingPower", function () {
    it("should update member power correctly", async function () {
      const newPower = 750;

      await expect(
        treasuryManagement.updateVotingPower(member1.address, newPower)
      )
        .to.emit(treasuryManagement, "VotingPowerUpdated")
        .withArgs(member1.address, newPower);

      expect(await treasuryManagement.votingPower(member1.address)).to.equal(newPower);
      expect(await treasuryManagement.totalVotingPower()).to.equal(1000 + newPower); // deployer's 1000 + new member
    });

    it("should update existing member power", async function () {
      // Give initial power
      await treasuryManagement.updateVotingPower(member1.address, 500);
      expect(await treasuryManagement.totalVotingPower()).to.equal(1500);

      // Update power
      await treasuryManagement.updateVotingPower(member1.address, 800);
      expect(await treasuryManagement.votingPower(member1.address)).to.equal(800);
      expect(await treasuryManagement.totalVotingPower()).to.equal(1800); // 1000 + 800
    });

    it("should allow setting power to zero", async function () {
      // Give initial power
      await treasuryManagement.updateVotingPower(member1.address, 500);
      expect(await treasuryManagement.totalVotingPower()).to.equal(1500);

      // Remove power
      await treasuryManagement.updateVotingPower(member1.address, 0);
      expect(await treasuryManagement.votingPower(member1.address)).to.equal(0);
      expect(await treasuryManagement.totalVotingPower()).to.equal(1000);
    });

    it("should reject zero address", async function () {
      await expect(
        treasuryManagement.updateVotingPower(ethers.ZeroAddress, 500)
      ).to.be.revertedWith("Invalid member address");
    });
  });

  describe("getProposal", function () {
    it("should return correct proposal details", async function () {
      // Give member1 voting power
      await treasuryManagement.updateVotingPower(member1.address, 500);

      // Create proposal
      const amount = ethers.parseEther("2");
      const description = "Development grant";
      await treasuryManagement.connect(member1).proposeTransfer(recipient.address, amount, description);

      const proposal = await treasuryManagement.getProposal(0);
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(amount);
      expect(proposal.description).to.equal(description);
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(0);
      expect(proposal.executed).to.be.false;
    });

    it("should reject invalid proposal ID", async function () {
      await expect(
        treasuryManagement.getProposal(999)
      ).to.be.revertedWith("Invalid proposal ID");
    });
  });

  describe("Treasury funding", function () {
    it("should accept Ether deposits", async function () {
      const depositAmount = ethers.parseEther("5");
      const initialBalance = await treasuryManagement.getTreasuryBalance();

      await member1.sendTransaction({
        to: await treasuryManagement.getAddress(),
        value: depositAmount
      });

      const finalBalance = await treasuryManagement.getTreasuryBalance();
      expect(finalBalance - initialBalance).to.equal(depositAmount);
    });
  });
});
