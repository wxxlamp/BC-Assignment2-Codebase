// SPDX-License-Identifier: MIT
import { expect } from "chai";
import { ethers } from "hardhat";

describe("TreasuryDAO - Comprehensive Tests", function () {
  let treasury: any;
  let govToken: any;
  let deployer: any;
  let member1: any;
  let member2: any;
  let recipient: any;

  beforeEach(async function () {
    [deployer, member1, member2, recipient] = await ethers.getSigners();
    const TreasuryDAOFactory = await ethers.getContractFactory("TreasuryDAO");
    treasury = await TreasuryDAOFactory.deploy();
    const govAddr = await treasury.governanceToken();
    const GovTokenFactory = await ethers.getContractFactory("GovernanceToken");
    govToken = GovTokenFactory.attach(govAddr);
  });

  describe("Initialization", function () {
    it("should mint initial governance tokens to deployer", async function () {
      const deployerBalance = await govToken.balanceOf(deployer.address);
      expect(deployerBalance).to.equal(ethers.utils.parseEther("1000"));
    });

    it("should deploy governance token contract", async function () {
      const govAddr = await treasury.governanceToken();
      expect(govAddr).to.not.equal(ethers.constants.AddressZero);
    });

    it("should set proposal counter to zero", async function () {
      expect(await treasury.proposalCounter()).to.equal(0);
    });

    it("should accept Ether deposits", async function () {
      await expect(
        deployer.sendTransaction({ to: treasury.address, value: ethers.utils.parseEther("5") })
      ).to.not.be.reverted;
      expect(await ethers.provider.getBalance(treasury.address)).to.equal(ethers.utils.parseEther("5"));
    });
  });

  describe("proposeTransfer", function () {
    it("should create a new proposal", async function () {
      const amount = ethers.utils.parseEther("1");
      await expect(
        treasury.connect(deployer).proposeTransfer(recipient.address, amount, "Test proposal")
      )
        .to.emit(treasury, "ProposalCreated")
        .withArgs(1, deployer.address, recipient.address, amount, "Test proposal");
      expect(await treasury.proposalCounter()).to.equal(1);
    });

    it("should store proposal details correctly", async function () {
      const amount = ethers.utils.parseEther("2");
      await treasury.connect(deployer).proposeTransfer(recipient.address, amount, "Payment");
      const proposal = await treasury.getProposal(1);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(amount);
      expect(proposal.description).to.equal("Payment");
      expect(proposal.executed).to.be.false;
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(0);
    });

    it("should reject proposals from members without voting power", async function () {
      await expect(
        treasury.connect(member1).proposeTransfer(recipient.address, ethers.utils.parseEther("1"), "Test")
      ).to.be.revertedWith("No voting power");
    });

    it("should reject proposals with zero address recipient", async function () {
      await expect(
        treasury.connect(deployer).proposeTransfer(ethers.constants.AddressZero, ethers.utils.parseEther("1"), "Test")
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("should reject proposals with zero amount", async function () {
      await expect(
        treasury.connect(deployer).proposeTransfer(recipient.address, 0, "Test")
      ).to.be.revertedWith("Amount must be greater than zero");
    });

    it("should allow multiple proposals", async function () {
      await treasury.connect(deployer).proposeTransfer(recipient.address, ethers.utils.parseEther("1"), "Proposal 1");
      await treasury.connect(deployer).proposeTransfer(recipient.address, ethers.utils.parseEther("2"), "Proposal 2");
      expect(await treasury.proposalCounter()).to.equal(2);
    });
  });

  describe("vote", function () {
    beforeEach(async function () {
      await treasury.connect(deployer).proposeTransfer(recipient.address, ethers.utils.parseEther("1"), "Test");
    });

    it("should record yes vote with correct weight", async function () {
      await expect(treasury.connect(deployer).vote(1, true))
        .to.emit(treasury, "Voted")
        .withArgs(1, deployer.address, true, ethers.utils.parseEther("1000"));
      const proposal = await treasury.getProposal(1);
      expect(proposal.yesVotes).to.equal(ethers.utils.parseEther("1000"));
    });

    it("should record no vote with correct weight", async function () {
      await treasury.connect(deployer).vote(1, false);
      const proposal = await treasury.getProposal(1);
      expect(proposal.noVotes).to.equal(ethers.utils.parseEther("1000"));
    });

    it("should prevent double voting", async function () {
      await treasury.connect(deployer).vote(1, true);
      await expect(
        treasury.connect(deployer).vote(1, true)
      ).to.be.revertedWith("Already voted");
    });

    it("should reject votes from accounts without voting power", async function () {
      await expect(
        treasury.connect(member1).vote(1, true)
      ).to.be.revertedWith("No voting power");
    });

    it("should reject votes on non-existent proposals", async function () {
      await expect(
        treasury.connect(deployer).vote(999, true)
      ).to.be.revertedWith("Invalid proposal");
    });

    it("should reject votes on already executed proposals", async function () {
      await deployer.sendTransaction({ to: treasury.address, value: ethers.utils.parseEther("10") });
      await treasury.connect(deployer).vote(1, true);
      await treasury.connect(deployer).executeTransfer(1);
      // Mint tokens to member1 to give them voting power
      await treasury.connect(deployer).mintGovernanceTokens(member1.address, ethers.utils.parseEther("100"));
      await expect(
        treasury.connect(member1).vote(1, true)
      ).to.be.revertedWith("Proposal already executed");
    });

    it("should track hasVoted mapping correctly", async function () {
      expect(await treasury.hasVoted(1, deployer.address)).to.be.false;
      await treasury.connect(deployer).vote(1, true);
      expect(await treasury.hasVoted(1, deployer.address)).to.be.true;
    });
  });

  describe("executeTransfer", function () {
    beforeEach(async function () {
      await deployer.sendTransaction({ to: treasury.address, value: ethers.utils.parseEther("10") });
      await treasury.connect(deployer).proposeTransfer(recipient.address, ethers.utils.parseEther("1"), "Payment");
    });

    it("should execute transfer when majority approves", async function () {
      await treasury.connect(deployer).vote(1, true);
      const initialBalance = await ethers.provider.getBalance(recipient.address);
      await expect(treasury.connect(deployer).executeTransfer(1))
        .to.emit(treasury, "TransferExecuted")
        .withArgs(1, recipient.address, ethers.utils.parseEther("1"));
      const finalBalance = await ethers.provider.getBalance(recipient.address);
      expect(finalBalance.sub(initialBalance)).to.equal(ethers.utils.parseEther("1"));
      const proposal = await treasury.getProposal(1);
      expect(proposal.executed).to.be.true;
    });

    it("should reject execution without majority (>50%)", async function () {
      // Give member1 some tokens so deployer doesn't have majority
      await treasury.connect(deployer).mintGovernanceTokens(member1.address, ethers.utils.parseEther("1000"));
      await treasury.connect(deployer).vote(1, true);
      await expect(
        treasury.connect(deployer).executeTransfer(1)
      ).to.be.revertedWith("Proposal not approved (needs >50%)");
    });

    it("should reject double execution", async function () {
      await treasury.connect(deployer).vote(1, true);
      await treasury.connect(deployer).executeTransfer(1);
      await expect(
        treasury.connect(deployer).executeTransfer(1)
      ).to.be.revertedWith("Already executed");
    });

    it("should reject execution of invalid proposal", async function () {
      await expect(
        treasury.connect(deployer).executeTransfer(999)
      ).to.be.revertedWith("Invalid proposal");
    });

    it("should reject execution when treasury has insufficient funds", async function () {
      await treasury.connect(deployer).proposeTransfer(recipient.address, ethers.utils.parseEther("100"), "Too much");
      await treasury.connect(deployer).vote(2, true);
      await expect(
        treasury.connect(deployer).executeTransfer(2)
      ).to.be.revertedWith("Insufficient treasury funds");
    });
  });

  describe("getProposal", function () {
    it("should return proposal details", async function () {
      const amount = ethers.utils.parseEther("3");
      await treasury.connect(deployer).proposeTransfer(recipient.address, amount, "Test proposal");
      const result = await treasury.getProposal(1);
      expect(result.to).to.equal(recipient.address);
      expect(result.amount).to.equal(amount);
      expect(result.description).to.equal("Test proposal");
      expect(result.executed).to.be.false;
    });
  });
});


