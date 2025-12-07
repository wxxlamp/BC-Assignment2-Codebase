const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TreasuryDAO", function () {
  let TreasuryDAO;
  let treasuryDAO;
  let owner, addr1, addr2, addr3;
  let initialVotingPower = 1000;

  beforeEach(async function () {
    TreasuryDAO = await ethers.getContractFactory("TreasuryDAO");
    [owner, addr1, addr2, addr3] = await ethers.getSigners();

    treasuryDAO = await TreasuryDAO.deploy();
  });

  describe("Deployment", function () {
    it("should set the right admin", async function () {
      expect(await treasuryDAO.admin()).to.equal(owner.address);
    });

    it("should set initial voting power correctly", async function () {
      expect(await treasuryDAO.totalVotingPower()).to.equal(initialVotingPower);
      expect(await treasuryDAO.votingPower(owner.address)).to.equal(initialVotingPower);
    });

    it("should have zero proposals initially", async function () {
      expect(await treasuryDAO.proposalCount()).to.equal(0);
    });
  });

  describe("Deposit", function () {
    it("should accept ETH deposits", async function () {
      const depositAmount = ethers.parseEther("1.0");
      
      await expect(() => 
        treasuryDAO.connect(addr1).deposit({ value: depositAmount })
      ).to.changeEtherBalances(
        [addr1, treasuryDAO], 
        [-depositAmount, depositAmount]
      );

      await expect(treasuryDAO.connect(addr1).deposit({ value: depositAmount }))
        .to.emit(treasuryDAO, "Deposited")
        .withArgs(addr1.address, depositAmount);
    });

    it("should revert if no ETH is sent", async function () {
      await expect(
        treasuryDAO.connect(addr1).deposit({ value: 0 })
      ).to.be.revertedWith("No ETH sent");
    });
  });

  describe("Proposal Creation", function () {
    it("should create a proposal successfully", async function () {
     
      const proposalAmount = ethers.parseEther("0.5");
      const description = "Fund development";

      await expect(treasuryDAO.proposeTransfer(addr1.address, proposalAmount, description))
        .to.emit(treasuryDAO, "ProposalCreated")
        .withArgs(0, owner.address, addr1.address, proposalAmount, description);

      expect(await treasuryDAO.proposalCount()).to.equal(1);

      const proposal = await treasuryDAO.getProposal(0);
      expect(proposal.to).to.equal(addr1.address);
      expect(proposal.amount).to.equal(proposalAmount);
      expect(proposal.description).to.equal(description);
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(0);
      expect(proposal.executed).to.be.false;
    });

    it("should revert if recipient is zero address", async function () {
     
      const proposalAmount = ethers.parseEther("0.5");
      await expect(
    
        treasuryDAO.proposeTransfer(ethers.ZeroAddress, proposalAmount, "Invalid recipient")
      ).to.be.revertedWith("Invalid recipient");
    });

    it("should revert if amount is zero", async function () {
      await expect(
        treasuryDAO.proposeTransfer(addr1.address, 0, "Zero amount")
      ).to.be.revertedWith("Amount must be > 0");
    });
  });

  describe("Voting", function () {
    beforeEach(async function () {
      // 修改点 6: 使用 ethers.parseEther()
      await treasuryDAO.connect(addr1).deposit({ value: ethers.parseEther("1.0") });
      await treasuryDAO.proposeTransfer(addr2.address, ethers.parseEther("0.5"), "Test proposal");
    });

    it("should allow voting with voting power", async function () {
      await expect(treasuryDAO.vote(0, true))
        .to.emit(treasuryDAO, "Voted")
        .withArgs(0, owner.address, true, initialVotingPower);

      const proposal = await treasuryDAO.getProposal(0);
      expect(proposal.yesVotes).to.equal(initialVotingPower);
      expect(proposal.noVotes).to.equal(0);
    });

    it("should prevent double voting", async function () {
      await treasuryDAO.vote(0, true);
      await expect(
        treasuryDAO.vote(0, false)
      ).to.be.revertedWith("Already voted");
    });

    it("should revert vote if no voting power", async function () {
      await expect(
        treasuryDAO.connect(addr1).vote(0, true)
      ).to.be.revertedWith("No voting power");
    });

    it("should revert vote on invalid proposal", async function () {
      await expect(
        treasuryDAO.vote(999, true)
      ).to.be.revertedWith("Invalid proposal");
    });

    it("should revert vote on executed proposal", async function () {
      await treasuryDAO.vote(0, true);
      await treasuryDAO.executeTransfer(0);

      await expect(
        treasuryDAO.vote(0, true)
      ).to.be.revertedWith("Already executed");
    });

    it("should not change previous vote if voting power changes later", async function () {
      await treasuryDAO.assignVotingPower(addr1.address, 500);
      await treasuryDAO.proposeTransfer(addr3.address, ethers.parseEther("0.2"), "Snapshot Test");
      await treasuryDAO.connect(addr1).vote(1, true);

      let proposal = await treasuryDAO.getProposal(1);
      expect(proposal.yesVotes).to.equal(500);

      await treasuryDAO.assignVotingPower(addr1.address, 900);
      proposal = await treasuryDAO.getProposal(1);

      expect(proposal.yesVotes).to.equal(500); 
    });

  });

  describe("Proposal Execution", function () {
    beforeEach(async function () {
      
      await treasuryDAO.connect(addr1).deposit({ value: ethers.parseEther("1.0") });
      await treasuryDAO.proposeTransfer(addr2.address, ethers.parseEther("0.5"), "Execution test");
    });

    it("should execute proposal if yesVotes > 50%", async function () {
      await treasuryDAO.vote(0, true);

      await expect(treasuryDAO.executeTransfer(0))
        .to.emit(treasuryDAO, "ProposalExecuted")
        .withArgs(0, addr2.address, ethers.parseEther("0.5"));

      const proposal = await treasuryDAO.getProposal(0);
      expect(proposal.executed).to.be.true;
    });

    it("should revert execution if yesVotes <= 50%", async function () {
      await treasuryDAO.vote(0, false);

      await expect(
        treasuryDAO.executeTransfer(0)
      ).to.be.revertedWith("Not enough yes votes");
    });

    it("should revert if insufficient treasury balance", async function () {
      // 修改点 8: 使用 ethers.parseEther()
      await treasuryDAO.proposeTransfer(addr3.address, ethers.parseEther("2.0"), "Overfund");
      await treasuryDAO.vote(1, true);

      await expect(
        treasuryDAO.executeTransfer(1)
      ).to.be.revertedWith("Insufficient treasury balance");
    });

    it("should prevent execution twice", async function () {
      await treasuryDAO.vote(0, true);
      await treasuryDAO.executeTransfer(0);

      await expect(
        treasuryDAO.executeTransfer(0)
      ).to.be.revertedWith("Already executed");
    });

    it("should revert execute on invalid proposal", async function () {
      await expect(
        treasuryDAO.executeTransfer(999)
      ).to.be.revertedWith("Invalid proposal");
    });

   it("should re-evaluate majority threshold based on updated total voting power before execution", async function () {
      await treasuryDAO.vote(0, true);
      await treasuryDAO.setTotalVotingPower(3000);

      // Fix: Change the expected custom error to "Not enough yes votes" actually thrown by the contract
      await expect(
        treasuryDAO.executeTransfer(0)
      ).to.be.revertedWith("Not enough yes votes"); 
    });

  });

  describe("Voting Power Management", function () {
    it("admin can assign voting power", async function () {
      const newPower = 500;
      await treasuryDAO.assignVotingPower(addr1.address, newPower);
      expect(await treasuryDAO.votingPower(addr1.address)).to.equal(newPower);
    });

    it("admin can update total voting power", async function () {
      const newTotal = 2000;
      await treasuryDAO.setTotalVotingPower(newTotal);
      expect(await treasuryDAO.totalVotingPower()).to.equal(newTotal);
    });

    it("should revert if non-admin tries to assign voting power", async function () {
      await expect(
        treasuryDAO.connect(addr1).assignVotingPower(addr2.address, 100)
      ).to.be.revertedWith("Admin only");
    });

    it("should revert if assigning to zero address", async function () {
      await expect(
        // 修改点 9: 使用 ethers.ZeroAddress
        treasuryDAO.assignVotingPower(ethers.ZeroAddress, 100)
      ).to.be.revertedWith("Zero address");
    });

    it("should revert if new total voting power is zero", async function () {
      await expect(
        treasuryDAO.setTotalVotingPower(0)
      ).to.be.revertedWith("Must be > 0");
    });

    it("should block execution if majority votes 'no'", async function () {
      // Fix Point 1: Manually create deposits and proposals to avoid interference from the proposal ID beforeEach
      // 修改点 10: 使用 ethers.parseEther()
      await treasuryDAO.connect(addr1).deposit({ value: ethers.parseEther("1.0") });
      await treasuryDAO.assignVotingPower(addr1.address, 500);
      await treasuryDAO.proposeTransfer(addr3.address, ethers.parseEther("0.3"), "Opposition case");

      // Fix Point 2: Adjust the voting logic to ensure that yesVotes do not meet the majority requirement (simulate the actual effect of "votes having the upper hand")
      await treasuryDAO.vote(0, false);    // owner 投 no (1000)
      await treasuryDAO.connect(addr1).vote(0, true); // addr1 投 yes (500)

      // Fix 3: Validation execution blocked, Matching contract actual error "Not enough yes votes"
      await expect(
        treasuryDAO.executeTransfer(0)
      ).to.be.revertedWith("Not enough yes votes");
    });

  });
});