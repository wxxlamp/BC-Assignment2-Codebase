const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TreasuryManagement", function () {
  let TreasuryManagement;
  let treasury;
  let governanceToken;
  let owner, voter1, voter2, recipient;

  beforeEach(async function () {
    [owner, voter1, voter2, recipient] = await ethers.getSigners();

    // MockERC20
    const MockERC20 = await ethers.getContractFactory("MockERC20");
    governanceToken = await MockERC20.deploy("GovToken", "GOV");

    // Mint initial supply to owner
    await governanceToken.mint(owner.address, 2000);

    // Transfer to voters
    await governanceToken.connect(owner).transfer(voter1.address, 1000);
    await governanceToken.connect(owner).transfer(voter2.address, 1000);

    TreasuryManagement = await ethers.getContractFactory("TreasuryManagement");
    treasury = await TreasuryManagement.deploy(governanceToken.target);

    // Fund treasury
    await owner.sendTransaction({ to: treasury.target, value: ethers.parseEther("1") });
  });

  // Unit Tests
  describe("Deployment", function () {
    it("Should set governance token", async function () {
      expect(await treasury.governanceToken()).to.equal(governanceToken.target);
    });

    it("Should revert if token address is zero", async function () {
      await expect(TreasuryManagement.deploy(ethers.ZeroAddress))
        .to.be.revertedWith("Invalid token address");
    });
  });

  describe("proposeTransfer", function () {
    it("Should create a proposal", async function () {
      await treasury.proposeTransfer(recipient.address, 100, "Test proposal");
      const proposal = await treasury.getProposal(0);
      expect(proposal[0]).to.equal(recipient.address);
      expect(proposal[1]).to.equal(100);
      expect(proposal[2]).to.equal("Test proposal");
    });

    it("Should revert if amount is zero", async function () {
      await expect(treasury.proposeTransfer(recipient.address, 0, "Test"))
        .to.be.revertedWith("Amount must be greater than 0");
    });
  });

  describe("vote", function () {
    beforeEach(async function () {
      await treasury.proposeTransfer(recipient.address, 100, "Test proposal");
    });

    it("Should allow voting yes", async function () {
      await treasury.connect(voter1).vote(0, true);
      const proposal = await treasury.getProposal(0);
      expect(proposal[3]).to.equal(1000);  // yesVotes
    });

    it("Should revert if no voting power", async function () {
      await expect(treasury.connect(owner).vote(0, true))
        .to.be.revertedWith("No voting power");
    });

    it("Should revert if already voted", async function () {
      await treasury.connect(voter1).vote(0, true);
      await expect(treasury.connect(voter1).vote(0, true))
        .to.be.revertedWith("Already voted");
    });
  });

  describe("executeTransfer", function () {
    beforeEach(async function () {
      await treasury.proposeTransfer(recipient.address, ethers.parseEther("0.5"), "Test proposal");
      await treasury.connect(voter1).vote(0, true);
      await treasury.connect(voter2).vote(0, true);  // Majority: 2000 > 2000/2
    });

    it("Should execute transfer", async function () {
      const initialBalance = await ethers.provider.getBalance(recipient.address);
      await treasury.executeTransfer(0);
      const newBalance = await ethers.provider.getBalance(recipient.address);
      expect(newBalance - initialBalance).to.equal(ethers.parseEther("0.5"));
    });

    it("Should revert if insufficient balance", async function () {
      await treasury.proposeTransfer(recipient.address, ethers.parseEther("2"), "Large proposal");
      await treasury.connect(voter1).vote(1, true);
      await treasury.connect(voter2).vote(1, true);
      await expect(treasury.executeTransfer(1))
        .to.be.revertedWith("Insufficient treasury balance");
    });
  });

  // Integration Tests
  describe("Full governance flow", function () {
    it("Should propose, vote, and execute", async function () {
      await treasury.proposeTransfer(recipient.address, 100, "Integrated proposal");
      await treasury.connect(voter1).vote(0, true);
      await treasury.connect(voter2).vote(0, false);  // yes:1000, no:1000 -> no majority
      await expect(treasury.executeTransfer(0)).to.be.revertedWith("Majority not reached");

      // Add more yes votes (simulate)
      await governanceToken.mint(owner.address, 1);
      await treasury.connect(owner).vote(0, true);  // Now yes:1001 > 1000.5
      await treasury.executeTransfer(0);
      const proposal = await treasury.getProposal(0);
      expect(proposal[5]).to.be.true;  // executed
    });

    it("Should emit events on key actions", async function () {
      await expect(treasury.proposeTransfer(recipient.address, 100, "Event proposal"))
        .to.emit(treasury, "ProposalCreated")
        .withArgs(0, recipient.address, 100, "Event proposal");
    });
  });
});