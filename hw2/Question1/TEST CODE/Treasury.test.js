const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Treasury", function () {
  let DAOTreasury, daot;
  let owner, proposer, voter1, voter2, recipient, zeroAddr;
  let MockToken;

  const INITIAL_SUPPLY = ethers.parseEther("10000"); // 10,000 tokens
  const TREASURY_ETH = ethers.parseEther("10"); // 10 ETH in treasury

  beforeEach(async function () {
    [owner, proposer, voter1, voter2, recipient, zeroAddr] = await ethers.getSigners();

    // Deploy mock ERC20 voting token
    MockToken = await ethers.getContractFactory("MockERC20");
    const token = await MockToken.deploy("GovernanceToken", "GOV", INITIAL_SUPPLY);
    await token.waitForDeployment();

    // Mint tokens to participants
    await token.transfer(proposer.address, ethers.parseEther("1000"));   // 10%
    await token.transfer(voter1.address, ethers.parseEther("3000"));     // 30%
    await token.transfer(voter2.address, ethers.parseEther("4000"));     // 40%
    // owner keeps 2000 (20%)

    // Deploy DAOTreasury
    DAOTreasury = await ethers.getContractFactory("Treasury");
    daot = await DAOTreasury.deploy(token.target);
    await daot.waitForDeployment();

    // Fund the treasury with ETH
    await owner.sendTransaction({
      to: daot.target,
      value: TREASURY_ETH,
    });

    // Attach token for convenience
    this.token = token;
  });

  describe("Deployment", function () {
    it("Should set correct voting token and total voting power", async function () {
      expect(await daot.votingToken()).to.equal(this.token.target);
      expect(await daot.totalVotingPower()).to.equal(INITIAL_SUPPLY);
    });
  });

  describe("proposeTransfer", function () {
    it("Should allow token holder to propose transfer", async function () {
      const tx = await daot.connect(proposer).proposeTransfer(
        recipient.address,
        ethers.parseEther("1"),
        "Fund marketing campaign"
      );

      await expect(tx)
        .to.emit(daot, "ProposalCreated")
        .withArgs(0, proposer.address, recipient.address, ethers.parseEther("1"));

      const proposal = await daot.getProposal(0);
      expect(proposal.proposer).to.equal(proposer.address);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(ethers.parseEther("1"));
      expect(proposal.executed).to.be.false;
    });

    it("Should revert if proposer has no tokens", async function () {
      await expect(
        daot.connect(zeroAddr).proposeTransfer(recipient.address, 1n, "Test")
      ).to.be.revertedWith("Only token holders can propose");
    });

    it("Should revert for zero address recipient", async function () {
      await expect(
        daot.connect(proposer).proposeTransfer(ethers.ZeroAddress, 1n, "Test")
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("Should revert for zero amount", async function () {
      await expect(
        daot.connect(proposer).proposeTransfer(recipient.address, 0, "Test")
      ).to.be.revertedWith("Amount must be positive");
    });
  });

  describe("vote", function () {
    beforeEach(async function () {
      await daot.connect(proposer).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test");
    });

    it("Should allow token holder to vote yes", async function () {
      const voterPower = await this.token.balanceOf(voter1.address); // 3000

      await expect(daot.connect(voter1).vote(0, true))
        .to.emit(daot, "Voted")
        .withArgs(0, voter1.address, true, voterPower);

      const proposal = await daot.getProposal(0);
      expect(proposal.yesVotes).to.equal(voterPower);
      expect(proposal.noVotes).to.equal(0n);
    });

    it("Should allow token holder to vote no", async function () {
      const voterPower = await this.token.balanceOf(voter2.address); // 4000
      await daot.connect(voter2).vote(0, false);

      const proposal = await daot.getProposal(0);
      expect(proposal.noVotes).to.equal(voterPower);
    });

    it("Should revert if already voted", async function () {
      await daot.connect(voter1).vote(0, true);
      await expect(daot.connect(voter1).vote(0, false))
        .to.be.revertedWith("Already voted");
    });

    it("Should revert if voting on non-existent proposal", async function () {
      await expect(daot.connect(voter1).vote(999, true))
        .to.be.revertedWith("Invalid proposal ID");
    });

    it("Should revert if proposal already executed", async function () {
      // First get enough votes
      await daot.connect(voter1).vote(0, true); // 3000
      await daot.connect(voter2).vote(0, true); // +4000 = 7000 > 5000 (50% of 10000)

      await daot.executeTransfer(0);

      await expect(daot.connect(owner).vote(0, true))
        .to.be.revertedWith("Proposal already executed");
    });

    it("Should revert if voter has no tokens", async function () {
      await expect(daot.connect(zeroAddr).vote(0, true))
        .to.be.revertedWith("No voting power");
    });
  });

  describe("executeTransfer", function () {
    beforeEach(async function () {
      await daot.connect(proposer).proposeTransfer(recipient.address, ethers.parseEther("2"), "Execute test");
    });

    it("Should execute transfer when yes votes > 50% total supply", async function () {
      // voter1 (30%) + voter2 (40%) = 70% > 50%
      await daot.connect(voter1).vote(0, true);
      await daot.connect(voter2).vote(0, true);

      const initialRecipientBalance = await ethers.provider.getBalance(recipient.address);
      const tx = await daot.executeTransfer(0);

      await expect(tx)
        .to.emit(daot, "TransferExecuted")
        .withArgs(0, recipient.address, ethers.parseEther("2"));

      await expect(tx)
        .to.changeEtherBalances(
          [daot, recipient],
          [-ethers.parseEther("2"), ethers.parseEther("2")]
        );

      const proposal = await daot.getProposal(0);
      expect(proposal.executed).to.be.true;
    });

    it("Should revert if not enough yes votes", async function () {
      // Only voter1 votes yes: 30% < 50%
      await daot.connect(voter1).vote(0, true);
      await expect(daot.executeTransfer(0))
        .to.be.revertedWith("Not enough yes votes");
    });

    it("Should revert if treasury has insufficient ETH", async function () {
      // Propose more than treasury has (10 ETH)
      await daot.connect(proposer).proposeTransfer(recipient.address, ethers.parseEther("20"), "Too much");
      await daot.connect(voter1).vote(1, true);
      await daot.connect(voter2).vote(1, true); // 70% yes

      await expect(daot.executeTransfer(1))
        .to.be.revertedWith("Insufficient treasury funds");
    });

    it("Should revert if already executed", async function () {
      await daot.connect(voter1).vote(0, true);
      await daot.connect(voter2).vote(0, true);
      await daot.executeTransfer(0);
      await expect(daot.executeTransfer(0))
        .to.be.revertedWith("Proposal already executed");
    });

    it("Should revert for invalid proposal ID", async function () {
      await expect(daot.executeTransfer(999))
        .to.be.revertedWith("Invalid proposal ID");
    });
  });

  describe("Edge Cases", function () {
  it("Should handle exactly 50% votes (should fail)", async function () {
    // Create a token with totalSupply = 2, so 1 vote = 50%
    const tinyToken = await MockToken.deploy("TinyToken", "TINY", 2n);
    await tinyToken.waitForDeployment();

    // Give 1 token to voter1 (50%), 1 to proposer (so they can propose)
    await tinyToken.transfer(voter1.address, 1n);
    await tinyToken.transfer(proposer.address, 1n);

    const dao = await DAOTreasury.deploy(tinyToken.target);
    await dao.waitForDeployment();

    // Fund treasury
    await owner.sendTransaction({ to: dao.target, value: ethers.parseEther("1") });

    // Propose
    await dao.connect(proposer).proposeTransfer(recipient.address, ethers.parseEther("0.1"), "50% test");

    // voter1 votes yes → 1 vote = 50% of totalSupply(2) → NOT > 50%
    await dao.connect(voter1).vote(0, true);

    // Should FAIL because 1 is not > (2 / 2) = 1
    await expect(dao.executeTransfer(0))
      .to.be.revertedWith("Not enough yes votes");
    });
  });
});