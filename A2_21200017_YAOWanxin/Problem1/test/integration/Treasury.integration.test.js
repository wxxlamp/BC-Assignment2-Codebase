const { expect } = require("chai");
const { ethers } = require("hardhat");
const { time } = require("@nomicfoundation/hardhat-network-helpers");

describe("TreasuryManagement - Integration Tests", function () {
  let treasuryManagement;
  let deployer, member1, member2, member3, member4, recipient1, recipient2;
  const VOTING_PERIOD = 5 * 60; // 5 minutes in seconds
  const QUORUM_THRESHOLD = 50; // 50%

  beforeEach(async function () {
    // Get signers
    [deployer, member1, member2, member3, member4, recipient1, recipient2] = await ethers.getSigners();

    // Deploy contract
    const TreasuryManagement = await ethers.getContractFactory("TreasuryManagement");
    treasuryManagement = await TreasuryManagement.deploy();

    // Fund the treasury with substantial amount for testing
    await deployer.sendTransaction({
      to: await treasuryManagement.getAddress(),
      value: ethers.parseEther("100")
    });

    // Set up voting power for multiple members with different weights
    await treasuryManagement.updateVotingPower(member1.address, 400); // 40% power
    await treasuryManagement.updateVotingPower(member2.address, 300); // 30% power
    await treasuryManagement.updateVotingPower(member3.address, 200); // 20% power
    await treasuryManagement.updateVotingPower(member4.address, 100); // 10% power
    // Deployer already has 1000 power from constructor
    // Total voting power: 1000 + 400 + 300 + 200 + 100 = 2000
  });

  describe("End-to-End Governance Workflow", function () {
    it("should complete full governance flow: proposal creation → voting → execution", async function () {
      const proposalAmount = ethers.parseEther("5");
      const description = "Development grant for Q1";

      // Step 1: Create proposal
      await expect(
        treasuryManagement.connect(member1).proposeTransfer(recipient1.address, proposalAmount, description)
      )
        .to.emit(treasuryManagement, "ProposalCreated")
        .withArgs(0, member1.address, recipient1.address, proposalAmount, description);

      const proposalId = 0;

      // Verify proposal was created correctly
      let proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.to).to.equal(recipient1.address);
      expect(proposal.amount).to.equal(proposalAmount);
      expect(proposal.executed).to.be.false;

      // Step 2: Members vote on the proposal
      // member1 (400 power) votes yes
      await expect(
        treasuryManagement.connect(member1).vote(proposalId, true)
      )
        .to.emit(treasuryManagement, "VoteCast")
        .withArgs(proposalId, member1.address, true, 400);

      // member2 (300 power) votes yes
      await treasuryManagement.connect(member2).vote(proposalId, true);

      // member3 (200 power) votes no
      await treasuryManagement.connect(member3).vote(proposalId, false);

      // member4 (100 power) votes no
      await treasuryManagement.connect(member4).vote(proposalId, false);

      // Verify vote tallies
      proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(700); // 400 + 300
      expect(proposal.noVotes).to.equal(300);  // 200 + 100

      // Step 3: Wait for voting period to end
      await time.increase(VOTING_PERIOD + 1);

      // Step 4: Execute the proposal
      const recipientBalanceBefore = await ethers.provider.getBalance(recipient1.address);
      const treasuryBalanceBefore = await treasuryManagement.getTreasuryBalance();

      await expect(
        treasuryManagement.executeTransfer(proposalId)
      )
        .to.emit(treasuryManagement, "TransferExecuted")
        .withArgs(proposalId, recipient1.address, proposalAmount);

      // Verify execution results
      const recipientBalanceAfter = await ethers.provider.getBalance(recipient1.address);
      const treasuryBalanceAfter = await treasuryManagement.getTreasuryBalance();

      expect(recipientBalanceAfter - recipientBalanceBefore).to.equal(proposalAmount);
      expect(treasuryBalanceBefore - treasuryBalanceAfter).to.equal(proposalAmount);

      // Verify proposal is marked as executed
      proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.executed).to.be.true;
    });

    it("should handle multiple members voting with different voting powers", async function () {
      const proposalAmount = ethers.parseEther("10");
      const description = "Infrastructure upgrade";

      // Create proposal
      await treasuryManagement.connect(member2).proposeTransfer(recipient1.address, proposalAmount, description);
      const proposalId = 0;

      // Test scenario: deployer (1000) + member4 (100) vote yes = 1100 votes
      // member1 (400) + member2 (300) + member3 (200) vote no = 900 votes
      // Total: 2000, Yes: 1100 (55%), No: 900 (45%) - Should pass

      await treasuryManagement.connect(deployer).vote(proposalId, true);
      await treasuryManagement.connect(member4).vote(proposalId, true);
      await treasuryManagement.connect(member1).vote(proposalId, false);
      await treasuryManagement.connect(member2).vote(proposalId, false);
      await treasuryManagement.connect(member3).vote(proposalId, false);

      // Verify vote distribution
      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(1100);
      expect(proposal.noVotes).to.equal(900);

      // Calculate percentage: 1100 / 2000 = 55% (should pass)
      const totalVotes = proposal.yesVotes + proposal.noVotes;
      const yesPercentage = (proposal.yesVotes * 100n) / totalVotes;
      expect(yesPercentage).to.equal(55n);
      expect(yesPercentage).to.be.greaterThan(QUORUM_THRESHOLD);

      // Execute after voting period
      await time.increase(VOTING_PERIOD + 1);

      await expect(
        treasuryManagement.executeTransfer(proposalId)
      ).to.emit(treasuryManagement, "TransferExecuted");
    });

    it("should pass proposal with sufficient votes", async function () {
      const proposalAmount = ethers.parseEther("3");
      const description = "Marketing campaign";

      // Create proposal
      await treasuryManagement.connect(member1).proposeTransfer(recipient2.address, proposalAmount, description);
      const proposalId = 0;

      // Scenario: Strong majority votes yes
      // deployer (1000) + member1 (400) + member2 (300) = 1700 yes
      // member3 (200) = 200 no
      // Total: 1900, Yes: 1700 (89.5%) - Should easily pass

      await treasuryManagement.connect(deployer).vote(proposalId, true);
      await treasuryManagement.connect(member1).vote(proposalId, true);
      await treasuryManagement.connect(member2).vote(proposalId, true);
      await treasuryManagement.connect(member3).vote(proposalId, false);

      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(1700);
      expect(proposal.noVotes).to.equal(200);

      // Wait for voting period
      await time.increase(VOTING_PERIOD + 1);

      // Should execute successfully
      const recipientBalanceBefore = await ethers.provider.getBalance(recipient2.address);

      await treasuryManagement.executeTransfer(proposalId);

      const recipientBalanceAfter = await ethers.provider.getBalance(recipient2.address);
      expect(recipientBalanceAfter - recipientBalanceBefore).to.equal(proposalAmount);
    });

    it("should fail proposal with insufficient votes", async function () {
      const proposalAmount = ethers.parseEther("2");
      const description = "Rejected proposal";

      // Create proposal
      await treasuryManagement.connect(member3).proposeTransfer(recipient1.address, proposalAmount, description);
      const proposalId = 0;

      // Scenario: Majority votes no
      // member3 (200) + member4 (100) = 300 yes
      // deployer (1000) + member1 (400) + member2 (300) = 1700 no
      // Total: 2000, Yes: 300 (15%) - Should fail

      await treasuryManagement.connect(member3).vote(proposalId, true);
      await treasuryManagement.connect(member4).vote(proposalId, true);
      await treasuryManagement.connect(deployer).vote(proposalId, false);
      await treasuryManagement.connect(member1).vote(proposalId, false);
      await treasuryManagement.connect(member2).vote(proposalId, false);

      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(300);
      expect(proposal.noVotes).to.equal(1700);

      // Wait for voting period
      await time.increase(VOTING_PERIOD + 1);

      // Should fail to execute
      await expect(
        treasuryManagement.executeTransfer(proposalId)
      ).to.be.revertedWith("Proposal did not pass quorum threshold");

      // Verify proposal is not executed
      const finalProposal = await treasuryManagement.getProposal(proposalId);
      expect(finalProposal.executed).to.be.false;
    });

    it("should track treasury balance changes after execution", async function () {
      const proposal1Amount = ethers.parseEther("8");
      const proposal2Amount = ethers.parseEther("12");

      // Initial treasury balance
      const initialBalance = await treasuryManagement.getTreasuryBalance();
      expect(initialBalance).to.equal(ethers.parseEther("100"));

      // Create and execute first proposal
      await treasuryManagement.connect(member1).proposeTransfer(recipient1.address, proposal1Amount, "First transfer");
      await treasuryManagement.connect(deployer).vote(0, true);
      await treasuryManagement.connect(member1).vote(0, true);
      await time.increase(VOTING_PERIOD + 1);
      await treasuryManagement.executeTransfer(0);

      // Check balance after first execution
      const balanceAfterFirst = await treasuryManagement.getTreasuryBalance();
      expect(balanceAfterFirst).to.equal(initialBalance - proposal1Amount);

      // Create and execute second proposal
      await treasuryManagement.connect(member2).proposeTransfer(recipient2.address, proposal2Amount, "Second transfer");
      await treasuryManagement.connect(deployer).vote(1, true);
      await treasuryManagement.connect(member2).vote(1, true);
      await time.increase(VOTING_PERIOD + 1);
      await treasuryManagement.executeTransfer(1);

      // Check balance after second execution
      const balanceAfterSecond = await treasuryManagement.getTreasuryBalance();
      expect(balanceAfterSecond).to.equal(initialBalance - proposal1Amount - proposal2Amount);
      expect(balanceAfterSecond).to.equal(ethers.parseEther("80")); // 100 - 8 - 12
    });

    it("should handle voting period expiration scenarios", async function () {
      const proposalAmount = ethers.parseEther("5");
      const description = "Time-sensitive proposal";

      // Create proposal
      await treasuryManagement.connect(member1).proposeTransfer(recipient1.address, proposalAmount, description);
      const proposalId = 0;

      // Vote during active period
      await treasuryManagement.connect(member1).vote(proposalId, true);
      await treasuryManagement.connect(member2).vote(proposalId, true);

      // Try to vote after half the voting period (should still work)
      await time.increase(VOTING_PERIOD / 2);
      await treasuryManagement.connect(member3).vote(proposalId, false);

      // Try to vote after voting period expires (should fail)
      await time.increase(VOTING_PERIOD / 2 + 1);
      await expect(
        treasuryManagement.connect(member4).vote(proposalId, false)
      ).to.be.revertedWith("Voting period has ended");

      // Try to execute before voting period ends (should fail)
      // Reset time to just before expiration
      const proposal = await treasuryManagement.getProposal(proposalId);
      const currentTime = await time.latest();
      const votingEndTime = proposal.creationTime + BigInt(VOTING_PERIOD);
      
      if (currentTime < votingEndTime) {
        await expect(
          treasuryManagement.executeTransfer(proposalId)
        ).to.be.revertedWith("Voting period not ended");
      }

      // Execute after voting period ends (should work if quorum met)
      // Votes: member1 (400) + member2 (300) = 700 yes, member3 (200) = 200 no
      // Total: 900, Yes: 700 (77.8%) - Should pass
      await treasuryManagement.executeTransfer(proposalId);

      const finalProposal = await treasuryManagement.getProposal(proposalId);
      expect(finalProposal.executed).to.be.true;
    });

    it("should handle multiple concurrent proposals with different outcomes", async function () {
      // Create three proposals
      await treasuryManagement.connect(member1).proposeTransfer(
        recipient1.address,
        ethers.parseEther("5"),
        "Proposal 1 - Should pass"
      );
      await treasuryManagement.connect(member2).proposeTransfer(
        recipient2.address,
        ethers.parseEther("3"),
        "Proposal 2 - Should fail"
      );
      await treasuryManagement.connect(member3).proposeTransfer(
        recipient1.address,
        ethers.parseEther("7"),
        "Proposal 3 - Should pass"
      );

      // Vote on proposal 0 - majority yes
      await treasuryManagement.connect(deployer).vote(0, true);
      await treasuryManagement.connect(member1).vote(0, true);
      await treasuryManagement.connect(member2).vote(0, false);

      // Vote on proposal 1 - majority no
      await treasuryManagement.connect(deployer).vote(1, false);
      await treasuryManagement.connect(member1).vote(1, false);
      await treasuryManagement.connect(member2).vote(1, true);

      // Vote on proposal 2 - majority yes
      await treasuryManagement.connect(deployer).vote(2, true);
      await treasuryManagement.connect(member3).vote(2, true);
      await treasuryManagement.connect(member4).vote(2, false);

      // Wait for voting period
      await time.increase(VOTING_PERIOD + 1);

      // Execute proposal 0 - should succeed
      await expect(
        treasuryManagement.executeTransfer(0)
      ).to.emit(treasuryManagement, "TransferExecuted");

      // Execute proposal 1 - should fail
      await expect(
        treasuryManagement.executeTransfer(1)
      ).to.be.revertedWith("Proposal did not pass quorum threshold");

      // Execute proposal 2 - should succeed
      await expect(
        treasuryManagement.executeTransfer(2)
      ).to.emit(treasuryManagement, "TransferExecuted");

      // Verify execution states
      const proposal0 = await treasuryManagement.getProposal(0);
      const proposal1 = await treasuryManagement.getProposal(1);
      const proposal2 = await treasuryManagement.getProposal(2);

      expect(proposal0.executed).to.be.true;
      expect(proposal1.executed).to.be.false;
      expect(proposal2.executed).to.be.true;
    });

    it("should handle edge case: exactly 50% votes (should fail quorum)", async function () {
      const proposalAmount = ethers.parseEther("1");
      const description = "Edge case: exactly 50%";

      // Create proposal
      await treasuryManagement.connect(member1).proposeTransfer(recipient1.address, proposalAmount, description);
      const proposalId = 0;

      // Vote to create exactly 50-50 split
      // deployer (1000) votes yes = 1000
      // member1 (400) + member2 (300) + member3 (200) + member4 (100) vote no = 1000
      // Total: 2000, Yes: 1000 (50%) - Should fail (needs > 50%)

      await treasuryManagement.connect(deployer).vote(proposalId, true);
      await treasuryManagement.connect(member1).vote(proposalId, false);
      await treasuryManagement.connect(member2).vote(proposalId, false);
      await treasuryManagement.connect(member3).vote(proposalId, false);
      await treasuryManagement.connect(member4).vote(proposalId, false);

      const proposal = await treasuryManagement.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(1000);
      expect(proposal.noVotes).to.equal(1000);

      // Wait for voting period
      await time.increase(VOTING_PERIOD + 1);

      // Should fail because it needs > 50%, not >= 50%
      await expect(
        treasuryManagement.executeTransfer(proposalId)
      ).to.be.revertedWith("Proposal did not pass quorum threshold");
    });

    it("should handle dynamic voting power changes between proposals", async function () {
      const proposalAmount = ethers.parseEther("4");

      // Create first proposal with current voting power
      await treasuryManagement.connect(member1).proposeTransfer(recipient1.address, proposalAmount, "Proposal 1");
      
      // member1 (400) votes yes
      await treasuryManagement.connect(member1).vote(0, true);

      // Change member1's voting power (simulating token balance change)
      await treasuryManagement.updateVotingPower(member1.address, 800);

      // Create second proposal with new voting power
      await treasuryManagement.connect(member1).proposeTransfer(recipient2.address, proposalAmount, "Proposal 2");

      // member1 now has 800 power for the second vote
      await treasuryManagement.connect(member1).vote(1, true);
      await treasuryManagement.connect(member2).vote(1, false);

      // Verify first proposal still has old vote count
      const proposal1 = await treasuryManagement.getProposal(0);
      expect(proposal1.yesVotes).to.equal(400); // Old power

      // Verify second proposal has new vote count
      const proposal2 = await treasuryManagement.getProposal(1);
      expect(proposal2.yesVotes).to.equal(800); // New power
      expect(proposal2.noVotes).to.equal(300);

      // Verify member1's current voting power
      expect(await treasuryManagement.votingPower(member1.address)).to.equal(800);
    });
  });
});
