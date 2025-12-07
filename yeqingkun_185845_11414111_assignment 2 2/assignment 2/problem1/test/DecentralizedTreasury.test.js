const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-network-helpers");

describe("DecentralizedTreasury", function () {
  async function deployTreasuryFixture() {
    const [owner, member1, member2, member3, recipient, unauthorized] = await ethers.getSigners();

    const DecentralizedTreasury = await ethers.getContractFactory("DecentralizedTreasury");
    const treasury = await DecentralizedTreasury.deploy();

    // Fund the treasury
    await owner.sendTransaction({
      to: await treasury.getAddress(),
      value: ethers.parseEther("10")
    });

    return { treasury, owner, member1, member2, member3, recipient, unauthorized };
  }

  describe("Deployment", function () {
    it("Should correctly set owner and initial voting power", async function () {
      const { treasury, owner } = await loadFixture(deployTreasuryFixture);

      expect(await treasury.owner()).to.equal(owner.address);
      expect(await treasury.votingPower(owner.address)).to.equal(100);
      expect(await treasury.totalVotingPower()).to.equal(100);
    });

    it("Should be able to receive Ether", async function () {
      const { treasury } = await loadFixture(deployTreasuryFixture);

      expect(await treasury.getTreasuryBalance()).to.equal(ethers.parseEther("10"));
    });
  });

  describe("Voting Power Assignment", function () {
    it("Owner should be able to assign voting power", async function () {
      const { treasury, owner, member1 } = await loadFixture(deployTreasuryFixture);

      await expect(treasury.connect(owner).assignVotingPower(member1.address, 50))
        .to.emit(treasury, "VotingPowerAssigned")
        .withArgs(
          member1.address,
          50,
          await ethers.provider.getBlock("latest").then(b => b.timestamp + 1)
        );

      expect(await treasury.votingPower(member1.address)).to.equal(50);
      expect(await treasury.totalVotingPower()).to.equal(150);
    });

    it("Non-owner should not be able to assign voting power", async function () {
      const { treasury, member1, unauthorized } = await loadFixture(deployTreasuryFixture);

      await expect(
        treasury.connect(unauthorized).assignVotingPower(member1.address, 50)
      ).to.be.revertedWith("Unauthorized: Only owner");
    });

    it("Should reject zero address", async function () {
      const { treasury, owner } = await loadFixture(deployTreasuryFixture);

      await expect(
        treasury.connect(owner).assignVotingPower(ethers.ZeroAddress, 50)
      ).to.be.revertedWith("Invalid member address");
    });

    it("Should reject zero voting power", async function () {
      const { treasury, owner, member1 } = await loadFixture(deployTreasuryFixture);

      await expect(
        treasury.connect(owner).assignVotingPower(member1.address, 0)
      ).to.be.revertedWith("Power must be greater than zero");
    });
  });

  describe("Proposal Creation", function () {
    it("Members with voting power should be able to create proposals", async function () {
      const { treasury, owner, recipient } = await loadFixture(deployTreasuryFixture);

      const amount = ethers.parseEther("1");
      const description = "Marketing budget";

      await expect(
        treasury.connect(owner).proposeTransfer(recipient.address, amount, description)
      ).to.emit(treasury, "ProposalCreated");

      const proposal = await treasury.getProposal(0);
      expect(proposal.proposer).to.equal(owner.address);
      expect(proposal.recipient).to.equal(recipient.address);
      expect(proposal.amount).to.equal(amount);
      expect(proposal.description).to.equal(description);
    });

    it("Users without voting power should not be able to create proposals", async function () {
      const { treasury, unauthorized, recipient } = await loadFixture(deployTreasuryFixture);

      await expect(
        treasury.connect(unauthorized).proposeTransfer(
          recipient.address,
          ethers.parseEther("1"),
          "Test"
        )
      ).to.be.revertedWith("No voting power");
    });

    it("Should reject proposals exceeding treasury balance", async function () {
      const { treasury, owner, recipient } = await loadFixture(deployTreasuryFixture);

      await expect(
        treasury.connect(owner).proposeTransfer(
          recipient.address,
          ethers.parseEther("100"),
          "Excessive amount"
        )
      ).to.be.revertedWith("Insufficient treasury balance");
    });

    it("Should reject empty description", async function () {
      const { treasury, owner, recipient } = await loadFixture(deployTreasuryFixture);

      await expect(
        treasury.connect(owner).proposeTransfer(
          recipient.address,
          ethers.parseEther("1"),
          ""
        )
      ).to.be.revertedWith("Description cannot be empty");
    });
  });

  describe("Voting", function () {
    it("Members should be able to vote yes", async function () {
      const { treasury, owner, member1, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).assignVotingPower(member1.address, 50);
      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Test proposal"
      );

      await expect(treasury.connect(member1).vote(0, true))
        .to.emit(treasury, "VoteCast")
        .withArgs(
          0,
          member1.address,
          true,
          50,
          await ethers.provider.getBlock("latest").then(b => b.timestamp + 1)
        );

      const proposal = await treasury.getProposal(0);
      expect(proposal.yesVotes).to.equal(50);
    });

    it("Members should be able to vote no", async function () {
      const { treasury, owner, member1, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).assignVotingPower(member1.address, 50);
      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Test proposal"
      );

      await treasury.connect(member1).vote(0, false);

      const proposal = await treasury.getProposal(0);
      expect(proposal.noVotes).to.equal(50);
    });

    it("Should reject duplicate voting", async function () {
      const { treasury, owner, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Test proposal"
      );

      await treasury.connect(owner).vote(0, true);

      await expect(
        treasury.connect(owner).vote(0, true)
      ).to.be.revertedWith("Already voted");
    });

    it("Should reject voting on non-existent proposal", async function () {
      const { treasury, owner } = await loadFixture(deployTreasuryFixture);

      await expect(
        treasury.connect(owner).vote(999, true)
      ).to.be.revertedWith("Proposal does not exist");
    });
  });

  describe("Proposal Execution", function () {
    it("Proposal with majority approval should be executable", async function () {
      const { treasury, owner, member1, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).assignVotingPower(member1.address, 60);
      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Approved proposal"
      );

      // owner has 100 votes, member1 has 60 votes, total 160 votes
      // Need > 50% i.e. > 80 votes
      await treasury.connect(owner).vote(0, true);

      const recipientBalanceBefore = await ethers.provider.getBalance(recipient.address);

      await expect(treasury.executeTransfer(0))
        .to.emit(treasury, "ProposalExecuted")
        .withArgs(
          0,
          recipient.address,
          ethers.parseEther("1"),
          await ethers.provider.getBlock("latest").then(b => b.timestamp + 1)
        );

      const recipientBalanceAfter = await ethers.provider.getBalance(recipient.address);
      expect(recipientBalanceAfter - recipientBalanceBefore).to.equal(ethers.parseEther("1"));

      const proposal = await treasury.getProposal(0);
      expect(proposal.executed).to.be.true;
    });

    it("Proposal without majority should not be executable", async function () {
      const { treasury, owner, member1, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).assignVotingPower(member1.address, 150);
      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Unapproved proposal"
      );

      // Total voting power is 250, so more than 125 votes are required
      await treasury.connect(owner).vote(0, true); // owner only has 100 votes

      await expect(
        treasury.executeTransfer(0)
      ).to.be.revertedWith("Proposal not approved");
    });

    it("Should reject duplicate execution", async function () {
      const { treasury, owner, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Test proposal"
      );

      await treasury.connect(owner).vote(0, true);
      await treasury.executeTransfer(0);

      await expect(
        treasury.executeTransfer(0)
      ).to.be.revertedWith("Proposal already executed");
    });
  });

  describe("Query Functions", function () {
    it("Should return voting statistics", async function () {
      const { treasury, owner, member1, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).assignVotingPower(member1.address, 50);
      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Test proposal"
      );

      await treasury.connect(owner).vote(0, true);
      await treasury.connect(member1).vote(0, false);

      const [yesVotes, noVotes, totalPower, percentage] = await treasury.getVotingStats(0);

      expect(yesVotes).to.equal(100);
      expect(noVotes).to.equal(50);
      expect(totalPower).to.equal(150);
      expect(percentage).to.equal(66); // 100/150 * 100 = 66
    });

    it("Should check voting status", async function () {
      const { treasury, owner, recipient } = await loadFixture(deployTreasuryFixture);

      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Test proposal"
      );

      expect(await treasury.hasVoted(0, owner.address)).to.be.false;

      await treasury.connect(owner).vote(0, true);

      expect(await treasury.hasVoted(0, owner.address)).to.be.true;
    });
  });

  describe("Integration Test: Complete DAO Governance Flow", function () {
    it("Should support multi-proposal multi-member voting scenario", async function () {
      const { treasury, owner, member1, member2, member3, recipient } = await loadFixture(deployTreasuryFixture);

      // Assign voting power
      await treasury.connect(owner).assignVotingPower(member1.address, 40);
      await treasury.connect(owner).assignVotingPower(member2.address, 30);
      await treasury.connect(owner).assignVotingPower(member3.address, 30);
      // Total voting power: 100 + 40 + 30 + 30 = 200

      // Create multiple proposals
      await treasury.connect(owner).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Proposal 1: Marketing Budget"
      );

      await treasury.connect(member1).proposeTransfer(
        recipient.address,
        ethers.parseEther("0.5"),
        "Proposal 2: Development Budget"
      );

      // Proposal 1 voting (should pass)
      await treasury.connect(owner).vote(0, true);    // 100 votes
      await treasury.connect(member1).vote(0, true);  // 40 votes
      // Total 140 votes > 100 votes (50%)

      // Proposal 2 voting (should fail)
      await treasury.connect(member2).vote(1, true); // 30 votes
      await treasury.connect(member3).vote(1, true); // 30 votes
      // Total 60 votes < 100 votes (50%)

      // Execute proposal 1
      await treasury.executeTransfer(0);
      const proposal1 = await treasury.getProposal(0);
      expect(proposal1.executed).to.be.true;

      // Attempt to execute proposal 2 should fail
      await expect(
        treasury.executeTransfer(1)
      ).to.be.revertedWith("Proposal not approved");
    });
  });
});
