const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");

describe("TreasuryManager", function () {
  async function deployTreasuryManagerFixture() {
    const [owner, member1, member2, member3, recipient, other] = await ethers.getSigners();
    
    const TreasuryManager = await ethers.getContractFactory("TreasuryManager");
    const treasury = await TreasuryManager.deploy();
    
    // Fund the treasury
    await owner.sendTransaction({
      to: treasury.target,
      value: ethers.parseEther("10")
    });
    
    return { treasury, owner, member1, member2, member3, recipient, other };
  }

  describe("Deployment", function () {
    it("Should deploy successfully", async function () {
      const { treasury } = await loadFixture(deployTreasuryManagerFixture);
      
      expect(await treasury.totalVotingPower()).to.equal(0);
      expect(await treasury.getProposalCount()).to.equal(0);
    });

    it("Should accept ether deposits", async function () {
      const { treasury } = await loadFixture(deployTreasuryManagerFixture);
      
      expect(await treasury.getTreasuryBalance()).to.be.gt(0);
    });
  });

  describe("Token Allocation", function () {
    it("Should allocate tokens to members", async function () {
      const { treasury, member1 } = await loadFixture(deployTreasuryManagerFixture);
      
      const tokenAmount = 1000;
      
      await expect(treasury.allocateTokens(member1.address, tokenAmount))
        .to.not.be.reverted;
      
      expect(await treasury.tokenBalances(member1.address)).to.equal(tokenAmount);
      expect(await treasury.totalVotingPower()).to.equal(tokenAmount);
    });

    it("Should fail with zero address", async function () {
      const { treasury } = await loadFixture(deployTreasuryManagerFixture);
      
      await expect(
        treasury.allocateTokens(ethers.ZeroAddress, 1000)
      ).to.be.revertedWith("Member address cannot be zero");
    });

    it("Should fail with zero amount", async function () {
      const { treasury, member1 } = await loadFixture(deployTreasuryManagerFixture);
      
      await expect(
        treasury.allocateTokens(member1.address, 0)
      ).to.be.revertedWith("Amount must be greater than zero");
    });

    it("Should accumulate tokens for multiple allocations", async function () {
      const { treasury, member1 } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member1.address, 500);
      
      expect(await treasury.tokenBalances(member1.address)).to.equal(1500);
      expect(await treasury.totalVotingPower()).to.equal(1500);
    });
  });

  describe("Proposal Creation", function () {
    it("Should allow member to create proposal", async function () {
      const { treasury, member1, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      
      const amount = ethers.parseEther("1");
      const description = "Payment for services";
      
      await expect(
        treasury.connect(member1).proposeTransfer(recipient.address, amount, description)
      ).to.emit(treasury, "ProposalCreated")
        .withArgs(0, member1.address, recipient.address, amount);
      
      expect(await treasury.getProposalCount()).to.equal(1);
    });

    it("Should fail when non-member tries to propose", async function () {
      const { treasury, other, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await expect(
        treasury.connect(other).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test")
      ).to.be.revertedWith("Only members can propose");
    });

    it("Should fail with zero recipient address", async function () {
      const { treasury, member1 } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      
      await expect(
        treasury.connect(member1).proposeTransfer(ethers.ZeroAddress, ethers.parseEther("1"), "Test")
      ).to.be.revertedWith("Recipient address cannot be zero");
    });

    it("Should fail with zero amount", async function () {
      const { treasury, member1, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      
      await expect(
        treasury.connect(member1).proposeTransfer(recipient.address, 0, "Test")
      ).to.be.revertedWith("Amount must be greater than zero");
    });

    it("Should fail with empty description", async function () {
      const { treasury, member1, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      
      await expect(
        treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "")
      ).to.be.revertedWith("Description cannot be empty");
    });

    it("Should fail when amount exceeds treasury balance", async function () {
      const { treasury, member1, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      
      const excessiveAmount = ethers.parseEther("100");
      
      await expect(
        treasury.connect(member1).proposeTransfer(recipient.address, excessiveAmount, "Too much")
      ).to.be.revertedWith("Insufficient treasury balance");
    });
  });

  describe("Voting", function () {
    it("Should allow member to vote yes", async function () {
      const { treasury, member1, member2, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 500);
      
      const proposalId = await treasury.connect(member1).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Test proposal"
      );
      
      await expect(treasury.connect(member2).vote(0, true))
        .to.emit(treasury, "VoteCast")
        .withArgs(0, member2.address, true, 500);
      
      const proposal = await treasury.getProposal(0);
      expect(proposal.yesVotes).to.equal(500);
    });

    it("Should allow member to vote no", async function () {
      const { treasury, member1, member2, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 500);
      
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test");
      
      await expect(treasury.connect(member2).vote(0, false))
        .to.emit(treasury, "VoteCast")
        .withArgs(0, member2.address, false, 500);
      
      const proposal = await treasury.getProposal(0);
      expect(proposal.noVotes).to.equal(500);
    });

    it("Should fail when voting on non-existent proposal", async function () {
      const { treasury, member1 } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      
      await expect(
        treasury.connect(member1).vote(999, true)
      ).to.be.revertedWith("Proposal does not exist");
    });

    it("Should fail when member votes twice", async function () {
      const { treasury, member1, member2, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 500);
      
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test");
      
      await treasury.connect(member2).vote(0, true);
      
      await expect(
        treasury.connect(member2).vote(0, true)
      ).to.be.revertedWith("Already voted");
    });

    it("Should fail when non-member tries to vote", async function () {
      const { treasury, member1, recipient, other } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test");
      
      await expect(
        treasury.connect(other).vote(0, true)
      ).to.be.revertedWith("No voting power");
    });

    it("Should fail when voting on executed proposal", async function () {
      const { treasury, member1, member2, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 1500);
      
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test");
      
      // Vote to execute
      await treasury.connect(member2).vote(0, true);
      
      await expect(
        treasury.connect(member1).vote(0, true)
      ).to.be.revertedWith("Proposal already executed");
    });
  });

  describe("Proposal Execution", function () {
    it("Should automatically execute when threshold reached", async function () {
      const { treasury, member1, member2, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 1500);
      
      const amount = ethers.parseEther("1");
      await treasury.connect(member1).proposeTransfer(recipient.address, amount, "Test");
      
      const recipientBalanceBefore = await ethers.provider.getBalance(recipient.address);
      
      // Member2 has 60% voting power (1500/2500), which is > 50%
      await expect(treasury.connect(member2).vote(0, true))
        .to.emit(treasury, "TransferExecuted")
        .withArgs(0, recipient.address, amount);
      
      const recipientBalanceAfter = await ethers.provider.getBalance(recipient.address);
      expect(recipientBalanceAfter - recipientBalanceBefore).to.equal(amount);
      
      const proposal = await treasury.getProposal(0);
      expect(proposal.executed).to.be.true;
    });

    it("Should not execute with insufficient votes", async function () {
      const { treasury, member1, member2, member3, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 500);
      await treasury.allocateTokens(member3.address, 1500);
      
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test");
      
      // Member2 has only 16.67% voting power (500/3000)
      await treasury.connect(member2).vote(0, true);
      
      const proposal = await treasury.getProposal(0);
      expect(proposal.executed).to.be.false;
    });

    it("Should fail manual execution without sufficient votes", async function () {
      const { treasury, member1, member2, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 1000);
      
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test");
      
      await treasury.connect(member2).vote(0, true);
      
      await expect(
        treasury.executeTransfer(0)
      ).to.be.revertedWith("Proposal has not reached passing threshold");
    });

    it("Should handle multiple proposals independently", async function () {
      const { treasury, member1, member2, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 1500);
      
      // Create two proposals
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("0.5"), "Proposal 1");
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("0.3"), "Proposal 2");
      
      // Execute first proposal
      await treasury.connect(member2).vote(0, true);
      
      const proposal1 = await treasury.getProposal(0);
      const proposal2 = await treasury.getProposal(1);
      
      expect(proposal1.executed).to.be.true;
      expect(proposal2.executed).to.be.false;
    });
  });

  describe("Proposal Queries", function () {
    it("Should return correct proposal details", async function () {
      const { treasury, member1, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      
      const amount = ethers.parseEther("1");
      const description = "Test proposal";
      
      await treasury.connect(member1).proposeTransfer(recipient.address, amount, description);
      
      const [proposer, recip, amt, desc, yesVotes, noVotes, executed, createdAt] = await treasury.getProposal(0);
      
      expect(proposer).to.equal(member1.address);
      expect(recip).to.equal(recipient.address);
      expect(amt).to.equal(amount);
      expect(desc).to.equal(description);
      expect(yesVotes).to.equal(0);
      expect(noVotes).to.equal(0);
      expect(executed).to.be.false;
      expect(createdAt).to.be.gt(0);
    });

    it("Should fail when querying non-existent proposal", async function () {
      const { treasury } = await loadFixture(deployTreasuryManagerFixture);
      
      await expect(
        treasury.getProposal(0)
      ).to.be.revertedWith("Proposal does not exist");
    });
  });

  describe("Integration Tests", function () {
    it("Should handle complete DAO workflow", async function () {
      const { treasury, owner, member1, member2, member3, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      // Allocate voting tokens
      await treasury.allocateTokens(member1.address, 2000);
      await treasury.allocateTokens(member2.address, 1500);
      await treasury.allocateTokens(member3.address, 1000);
      
      expect(await treasury.totalVotingPower()).to.equal(4500);
      
      // Create proposal
      const amount = ethers.parseEther("2");
      await treasury.connect(member1).proposeTransfer(recipient.address, amount, "Team payment");
      
      // Members vote
      await treasury.connect(member1).vote(0, true);  // 2000 yes votes (44.4%)
      await treasury.connect(member3).vote(0, false); // 1000 no votes
      
      // Proposal not executed yet (44.4% < 50%)
      let proposal = await treasury.getProposal(0);
      expect(proposal.executed).to.be.false;
      
      // Member2 votes yes, pushing over 50%
      const recipientBalanceBefore = await ethers.provider.getBalance(recipient.address);
      await treasury.connect(member2).vote(0, true); // 1500 yes votes (total 77.8%)
      
      // Proposal should be executed
      proposal = await treasury.getProposal(0);
      expect(proposal.executed).to.be.true;
      
      const recipientBalanceAfter = await ethers.provider.getBalance(recipient.address);
      expect(recipientBalanceAfter - recipientBalanceBefore).to.equal(amount);
    });

    it("Should handle rejected proposal", async function () {
      const { treasury, member1, member2, member3, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      await treasury.allocateTokens(member1.address, 1000);
      await treasury.allocateTokens(member2.address, 1000);
      await treasury.allocateTokens(member3.address, 1500);
      
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1"), "Rejected");
      
      // Majority votes no
      await treasury.connect(member2).vote(0, false);
      await treasury.connect(member3).vote(0, false);
      
      const proposal = await treasury.getProposal(0);
      expect(proposal.executed).to.be.false;
      expect(proposal.noVotes).to.equal(2500);
    });

    it("Should handle deposit and withdrawal cycle", async function () {
      const { treasury, owner, member1, recipient } = await loadFixture(deployTreasuryManagerFixture);
      
      const initialBalance = await treasury.getTreasuryBalance();
      
      // Additional deposit
      await treasury.connect(owner).deposit({ value: ethers.parseEther("5") });
      expect(await treasury.getTreasuryBalance()).to.equal(initialBalance + ethers.parseEther("5"));
      
      // Create and execute proposal
      await treasury.allocateTokens(member1.address, 2000);
      await treasury.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("3"), "Withdrawal");
      await treasury.connect(member1).vote(0, true);
      
      expect(await treasury.getTreasuryBalance()).to.be.lt(initialBalance + ethers.parseEther("5"));
    });
  });
});
