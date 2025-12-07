// test/DAOTreasury.test.js
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DAOTreasury", function () {
  let DAOTreasury;
  let daoTreasury;
  let GovernanceToken;
  let governanceToken;
  let owner;
  let alice;
  let bob;
  let charlie;
  let addrs;

  const initialSupply = ethers.utils.parseEther("10000");
  const proposalAmount = ethers.utils.parseEther("100");

  before(async function () {
    // Get signers
    [owner, alice, bob, charlie, ...addrs] = await ethers.getSigners();

    // Deploy governance token
    const ERC20 = await ethers.getContractFactory("ERC20Mock");
    governanceToken = await ERC20.deploy("GovernanceToken", "GT");
    await governanceToken.deployed();

    // Mint initial tokens
    await governanceToken.mint(alice.address, initialSupply.div(2));
    await governanceToken.mint(bob.address, initialSupply.div(3));
    await governanceToken.mint(charlie.address, initialSupply.div(6));

    // Deploy DAO Treasury
    DAOTreasury = await ethers.getContractFactory("DAOTreasury");
    daoTreasury = await DAOTreasury.deploy(governanceToken.address);
    await daoTreasury.deployed();

    // Fund the treasury
    await owner.sendTransaction({
      to: daoTreasury.address,
      value: ethers.utils.parseEther("1000")
    });
  });

  describe("Proposal Creation", function () {
    it("Should create a new proposal", async function () {
      const tx = await daoTreasury.connect(alice).proposeTransfer(
        bob.address,
        proposalAmount,
        "Test proposal"
      );

      const receipt = await tx.wait();
      const proposalId = receipt.events[0].args.proposalId;

      expect(proposalId).to.equal(1);
      expect(await daoTreasury.proposalCount()).to.equal(1);

      const proposal = await daoTreasury.getProposal(proposalId);
      expect(proposal.to).to.equal(bob.address);
      expect(proposal.amount).to.equal(proposalAmount);
      expect(proposal.description).to.equal("Test proposal");
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(0);
      expect(proposal.executed).to.be.false;
    });

    it("Should revert with invalid recipient", async function () {
      await expect(
        daoTreasury.connect(alice).proposeTransfer(
          ethers.constants.AddressZero,
          proposalAmount,
          "Invalid proposal"
        )
      ).to.be.revertedWith("Invalid recipient");
    });

    it("Should revert with zero amount", async function () {
      await expect(
        daoTreasury.connect(alice).proposeTransfer(
          bob.address,
          0,
          "Zero amount proposal"
        )
      ).to.be.revertedWith("Amount must be positive");
    });
  });

  describe("Voting", function () {
    let proposalId;

    beforeEach(async function () {
      const tx = await daoTreasury.connect(alice).proposeTransfer(
        bob.address,
        proposalAmount,
        "Test proposal"
      );
      const receipt = await tx.wait();
      proposalId = receipt.events[0].args.proposalId;
    });

    it("Should allow voting", async function () {
      // Alice votes yes
      await daoTreasury.connect(alice).vote(proposalId, true);

      // Check vote was recorded
      expect(await daoTreasury.hasVoted(alice.address, proposalId)).to.be.true;

      // Check vote counts
      const proposal = await daoTreasury.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(initialSupply.div(2));

      // Bob votes no
      await daoTreasury.connect(bob).vote(proposalId, false);

      // Check vote was recorded
      expect(await daoTreasury.hasVoted(bob.address, proposalId)).to.be.true;

      // Check vote counts
      const updatedProposal = await daoTreasury.getProposal(proposalId);
      expect(updatedProposal.yesVotes).to.equal(initialSupply.div(2));
      expect(updatedProposal.noVotes).to.equal(initialSupply.div(3));
    });

    it("Should revert with invalid proposal ID", async function () {
      await expect(
        daoTreasury.connect(alice).vote(0, true)
      ).to.be.revertedWith("Invalid proposal ID");

      await expect(
        daoTreasury.connect(alice).vote(proposalId + 1, true)
      ).to.be.revertedWith("Invalid proposal ID");
    });

    it("Should prevent double voting", async function () {
      await daoTreasury.connect(alice).vote(proposalId, true);

      await expect(
        daoTreasury.connect(alice).vote(proposalId, true)
      ).to.be.revertedWith("Already voted");
    });

    it("Should revert with no voting power", async function () {
      await expect(
        daoTreasury.connect(addrs[0]).vote(proposalId, true)
      ).to.be.revertedWith("No voting power");
    });
  });

  describe("Proposal Execution", function () {
    let proposalId;

    beforeEach(async function () {
      const tx = await daoTreasury.connect(alice).proposeTransfer(
        bob.address,
        proposalAmount,
        "Test proposal"
      );
      const receipt = await tx.wait();
      proposalId = receipt.events[0].args.proposalId;
    });

    it("Should execute a proposal with majority vote", async function () {
      // Alice votes yes (has majority)
      await daoTreasury.connect(alice).vote(proposalId, true);

      // Check initial balance
      const initialBalance = await ethers.provider.getBalance(daoTreasury.address);

      // Execute proposal
      await daoTreasury.connect(alice).executeTransfer(proposalId);

      // Check balances
      const finalBalance = await ethers.provider.getBalance(daoTreasury.address);
      expect(finalBalance).to.equal(initialBalance.sub(proposalAmount));

      const bobBalance = await ethers.provider.getBalance(bob.address);
      // Note: In a real test, we would track Bob's initial balance

      // Check proposal status
      const executedProposal = await daoTreasury.getProposal(proposalId);
      expect(executedProposal.executed).to.be.true;
    });

    it("Should revert with invalid proposal ID", async function () {
      await expect(
        daoTreasury.connect(alice).executeTransfer(0)
      ).to.be.revertedWith("Invalid proposal ID");

      await expect(
        daoTreasury.connect(alice).executeTransfer(proposalId + 1)
      ).to.be.revertedWith("Invalid proposal ID");
    });

    it("Should revert if proposal already executed", async function () {
      await daoTreasury.connect(alice).vote(proposalId, true);
      await daoTreasury.connect(alice).executeTransfer(proposalId);

      await expect(
        daoTreasury.connect(alice).executeTransfer(proposalId)
      ).to.be.revertedWith("Proposal already executed");
    });

    it("Should revert with insufficient votes", async function () {
      // Only Bob votes (not enough for quorum)
      await daoTreasury.connect(bob).vote(proposalId, true);

      await expect(
        daoTreasury.connect(alice).executeTransfer(proposalId)
      ).to.be.revertedWith("Insufficient votes");
    });

    it("Should revert with insufficient funds", async function () {
      const largeAmount = ethers.utils.parseEther("2000");

      // Create proposal with amount larger than treasury balance
      const tx = await daoTreasury.connect(alice).proposeTransfer(
        charlie.address,
        largeAmount,
        "High amount proposal"
      );
      const receipt = await tx.wait();
      const highAmountProposalId = receipt.events[0].args.proposalId;

      await daoTreasury.connect(alice).vote(highAmountProposalId, true);

      await expect(
        daoTreasury.connect(alice).executeTransfer(highAmountProposalId)
      ).to.be.revertedWith("Insufficient ETH");
    });
  });

  describe("Receive Function", function () {
    it("Should receive ETH correctly", async function () {
      const amount = ethers.utils.parseEther("1");
      const initialBalance = await ethers.provider.getBalance(daoTreasury.address);

      // Send ETH to contract
      await owner.sendTransaction({
        to: daoTreasury.address,
        value: amount
      });

      const finalBalance = await ethers.provider.getBalance(daoTreasury.address);
      expect(finalBalance).to.equal(initialBalance.add(amount));
    });
  });
});