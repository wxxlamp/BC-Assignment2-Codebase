const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DecentralizedTreasury", function () {
  let decentralizedTreasury;
  let admin, member1, member2, nonMember, recipient;
  const INITIAL_VOTING_POWER = 100;
  const PROPOSAL_AMOUNT = ethers.parseEther("1.0");
  const FUNDING_AMOUNT = ethers.parseEther("10.0");

  beforeEach(async function () {
    [admin, member1, member2, nonMember, recipient] = await ethers.getSigners();

    const DecentralizedTreasury = await ethers.getContractFactory("DecentralizedTreasury");
    decentralizedTreasury = await DecentralizedTreasury.deploy();
    await decentralizedTreasury.waitForDeployment();

    // Fund the treasury
    await admin.sendTransaction({
      to: decentralizedTreasury.target,
      value: FUNDING_AMOUNT
    });
  });

  describe("Deployment", function () {
    it("Should set the correct admin and initial voting power", async function () {
      expect(await decentralizedTreasury.admin()).to.equal(admin.address);
      expect(await decentralizedTreasury.votingPower(admin.address)).to.equal(INITIAL_VOTING_POWER);
      expect(await decentralizedTreasury.totalVotingPower()).to.equal(INITIAL_VOTING_POWER);
    });
  });

  describe("Voting Power Management", function () {
    it("Should allow admin to grant voting power", async function () {
      const votingPowerAmount = 50;

      await expect(decentralizedTreasury.connect(admin).grantVotingPower(member1.address, votingPowerAmount))
        .to.emit(decentralizedTreasury, "VotingPowerGranted");

      expect(await decentralizedTreasury.votingPower(member1.address)).to.equal(votingPowerAmount);
    });

    it("Should reject voting power grant by non-admin", async function () {
      await expect(
        decentralizedTreasury.connect(member1).grantVotingPower(member2.address, 50)
      ).to.be.revertedWith("Only admin can call this");
    });
  });

  describe("Proposal Creation", function () {
    beforeEach(async function () {
      await decentralizedTreasury.connect(admin).grantVotingPower(member1.address, 50);
    });

    it("Should allow members to create proposals", async function () {
      const description = "Fund development project";

      await expect(decentralizedTreasury.connect(member1).proposeTransfer(recipient.address, PROPOSAL_AMOUNT, description))
        .to.emit(decentralizedTreasury, "ProposalCreated");

      expect(await decentralizedTreasury.proposalCount()).to.equal(1);
    });

    it("Should reject proposal creation by non-members", async function () {
      await expect(
        decentralizedTreasury.connect(nonMember).proposeTransfer(recipient.address, PROPOSAL_AMOUNT, "Test")
      ).to.be.revertedWith("Not a DAO member");
    });
  });

  describe("Voting", function () {
    beforeEach(async function () {
      await decentralizedTreasury.connect(admin).grantVotingPower(member1.address, 50);
      await decentralizedTreasury.connect(admin).grantVotingPower(member2.address, 30);
      await decentralizedTreasury.connect(member1).proposeTransfer(recipient.address, PROPOSAL_AMOUNT, "Test proposal");
    });

    it("Should allow members to vote", async function () {
      await expect(decentralizedTreasury.connect(member1).vote(0, true))
        .to.emit(decentralizedTreasury, "VoteCast");

      const proposal = await decentralizedTreasury.getProposal(0);
      expect(proposal.yesVotes).to.equal(50);
    });

    it("Should prevent double voting", async function () {
      await decentralizedTreasury.connect(member1).vote(0, true);

      await expect(
        decentralizedTreasury.connect(member1).vote(0, false)
      ).to.be.revertedWith("Already voted on this proposal");
    });
  });

  describe("Proposal Execution", function () {
    beforeEach(async function () {
      await decentralizedTreasury.connect(admin).grantVotingPower(member1.address, 50);
      await decentralizedTreasury.connect(admin).grantVotingPower(member2.address, 30);
      await decentralizedTreasury.connect(member1).proposeTransfer(recipient.address, PROPOSAL_AMOUNT, "Test proposal");
    });

    it("Should execute proposal with majority approval", async function () {
      await decentralizedTreasury.connect(member1).vote(0, true);
      await decentralizedTreasury.connect(member2).vote(0, true);
      await decentralizedTreasury.connect(admin).vote(0, true);

      const recipientBalanceBefore = await ethers.provider.getBalance(recipient.address);

      await expect(decentralizedTreasury.executeTransfer(0))
        .to.emit(decentralizedTreasury, "TransferExecuted");

      const recipientBalanceAfter = await ethers.provider.getBalance(recipient.address);
      expect(recipientBalanceAfter - recipientBalanceBefore).to.equal(PROPOSAL_AMOUNT);
    });

    it("Should reject execution without majority approval", async function () {
      await decentralizedTreasury.connect(member1).vote(0, true);

      await expect(
        decentralizedTreasury.executeTransfer(0)
      ).to.be.revertedWith("Proposal has not reached majority approval (>50%)");
    });
  });
});