const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TreasuryManagement", function () {
  let TreasuryManagement;
  let treasury;
  let admin;
  let member1;
  let member2;
  let member3;
  let nonMember;
  let recipient;

  const initialPowers = [
    ethers.BigNumber.from("1000"),
    ethers.BigNumber.from("2000"),
    ethers.BigNumber.from("3000")
  ];

  const PROPOSAL_AMOUNT = ethers.utils.parseEther("1.0");
  const TREASURY_DEPOSIT = ethers.utils.parseEther("10.0");

  beforeEach(async function () {
    [admin, member1, member2, member3, nonMember, recipient] = await ethers.getSigners();
    
    const initialMembers = [member1.address, member2.address, member3.address];
    
    TreasuryManagement = await ethers.getContractFactory("TreasuryManagement");
    treasury = await TreasuryManagement.deploy(initialMembers, initialPowers);
    
    await admin.sendTransaction({
      to: treasury.address,
      value: TREASURY_DEPOSIT
    });
  });

  describe("Deployment", function () {
    it("Should set the right admin", async function () {
      expect(await treasury.admin()).to.equal(admin.address);
    });

    it("Should initialize voting power correctly", async function () {
      expect(await treasury.votingPower(member1.address)).to.equal(initialPowers[0]);
      expect(await treasury.votingPower(member2.address)).to.equal(initialPowers[1]);
      expect(await treasury.votingPower(member3.address)).to.equal(initialPowers[2]);
    });

    it("Should calculate total voting power correctly", async function () {
      const totalPower = initialPowers[0].add(initialPowers[1]).add(initialPowers[2]);
      expect(await treasury.totalVotingPower()).to.equal(totalPower);
    });

    it("Should not initialize with invalid parameters", async function () {
      const invalidMembers = [member1.address, member2.address];
      const invalidPowers = [ethers.BigNumber.from("1000")]; 
      
      await expect(
        TreasuryManagement.deploy(invalidMembers, invalidPowers)
      ).to.be.revertedWith("Arrays length mismatch");
    });

    it("Should not initialize with zero address", async function () {
      const invalidMembers = [ethers.constants.AddressZero];
      const invalidPowers = [ethers.BigNumber.from("1000")];
      
      await expect(
        TreasuryManagement.deploy(invalidMembers, invalidPowers)
      ).to.be.revertedWith("Invalid member address");
    });

    it("Should not initialize with zero voting power", async function () {
      const invalidMembers = [member1.address];
      const invalidPowers = [ethers.BigNumber.from("0")];
      
      await expect(
        TreasuryManagement.deploy(invalidMembers, invalidPowers)
      ).to.be.revertedWith("Voting power must be greater than 0");
    });
  });

  describe("Receive Function", function () {
    it("Should accept Ether deposits", async function () {
      const depositAmount = ethers.utils.parseEther("5.0");
      
      await expect(
        admin.sendTransaction({
          to: treasury.address,
          value: depositAmount
        })
      ).to.emit(treasury, "TreasuryDeposit")
       .withArgs(admin.address, depositAmount);

      const treasuryBalance = await treasury.getTreasuryBalance();
      expect(treasuryBalance).to.equal(TREASURY_DEPOSIT.add(depositAmount));
    });
  });

  describe("Proposal Creation", function () {
    it("Should create proposal successfully", async function () {
      await expect(
        treasury.connect(member1).proposeTransfer(
          recipient.address,
          PROPOSAL_AMOUNT,
          "Funding for project development"
        )
      ).to.emit(treasury, "ProposalCreated")
       .withArgs(
         1,
         member1.address,
         recipient.address,
         PROPOSAL_AMOUNT,
         "Funding for project development"
       );

      expect(await treasury.proposalCount()).to.equal(1);
      
      const proposal = await treasury.getProposal(1);
      expect(proposal.id).to.equal(1);
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(PROPOSAL_AMOUNT);
      expect(proposal.executed).to.be.false;
    });

    it("Should not allow non-members to create proposals", async function () {
      await expect(
        treasury.connect(nonMember).proposeTransfer(
          recipient.address,
          PROPOSAL_AMOUNT,
          "Test proposal"
        )
      ).to.be.revertedWith("Only members with voting power can call this function");
    });

    it("Should not create proposal with zero address", async function () {
      await expect(
        treasury.connect(member1).proposeTransfer(
          ethers.constants.AddressZero,
          PROPOSAL_AMOUNT,
          "Invalid proposal"
        )
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("Should not create proposal with zero amount", async function () {
      await expect(
        treasury.connect(member1).proposeTransfer(
          recipient.address,
          0,
          "Zero amount proposal"
        )
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should not create proposal with insufficient funds", async function () {
      const excessiveAmount = TREASURY_DEPOSIT.add(ethers.utils.parseEther("1.0"));
      
      await expect(
        treasury.connect(member1).proposeTransfer(
          recipient.address,
          excessiveAmount,
          "Excessive amount proposal"
        )
      ).to.be.revertedWith("Insufficient treasury funds");
    });

    it("Should not create proposal with empty description", async function () {
      await expect(
        treasury.connect(member1).proposeTransfer(
          recipient.address,
          PROPOSAL_AMOUNT,
          ""
        )
      ).to.be.revertedWith("Description cannot be empty");
    });
  });

  describe("Voting", function () {
    let proposalId;

    beforeEach(async function () {
      await treasury.connect(member1).proposeTransfer(
        recipient.address,
        PROPOSAL_AMOUNT,
        "Test proposal for voting"
      );
      proposalId = 1;
    });

    it("Should vote yes successfully", async function () {
      await expect(
        treasury.connect(member1).vote(proposalId, true)
      ).to.emit(treasury, "VoteCast")
       .withArgs(proposalId, member1.address, true, initialPowers[0]);

      const proposal = await treasury.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(initialPowers[0]);
      expect(proposal.noVotes).to.equal(0);
      expect(await treasury.hasVoted(proposalId, member1.address)).to.be.true;
    });

    it("Should vote no successfully", async function () {
      await expect(
        treasury.connect(member2).vote(proposalId, false)
      ).to.emit(treasury, "VoteCast")
       .withArgs(proposalId, member2.address, false, initialPowers[1]);

      const proposal = await treasury.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(initialPowers[1]);
      expect(await treasury.hasVoted(proposalId, member2.address)).to.be.true;
    });

    it("Should not allow non-members to vote", async function () {
      await expect(
        treasury.connect(nonMember).vote(proposalId, true)
      ).to.be.revertedWith("Only members with voting power can call this function");
    });

    it("Should not allow voting on non-existent proposal", async function () {
      await expect(
        treasury.connect(member1).vote(999, true)
      ).to.be.revertedWith("Proposal does not exist");
    });

    it("Should not allow voting on executed proposal", async function () {
      await treasury.connect(member1).vote(proposalId, true);
      await treasury.connect(member2).vote(proposalId, true);
      await treasury.connect(member3).vote(proposalId, true);
      await treasury.executeTransfer(proposalId);

      await expect(
        treasury.connect(member1).vote(proposalId, true)
      ).to.be.revertedWith("Proposal already executed");
    });

    it("Should not allow double voting", async function () {
      await treasury.connect(member1).vote(proposalId, true);
      
      await expect(
        treasury.connect(member1).vote(proposalId, false)
      ).to.be.revertedWith("Already voted on this proposal");
    });
  });

  describe("Proposal Execution", function () {
    let proposalId;

    beforeEach(async function () {
      await treasury.connect(member1).proposeTransfer(
        recipient.address,
        PROPOSAL_AMOUNT,
        "Test proposal for execution"
      );
      proposalId = 1;
    });

    it("Should execute successful proposal", async function () {
      await treasury.connect(member2).vote(proposalId, true);
      await treasury.connect(member3).vote(proposalId, true);
      
      const recipientBalanceBefore = await ethers.provider.getBalance(recipient.address);
      
      await expect(
        treasury.executeTransfer(proposalId)
      ).to.emit(treasury, "TransferExecuted")
       .withArgs(proposalId, recipient.address, PROPOSAL_AMOUNT);

      const proposal = await treasury.getProposal(proposalId);
      expect(proposal.executed).to.be.true;

      const recipientBalanceAfter = await ethers.provider.getBalance(recipient.address);
      expect(recipientBalanceAfter.sub(recipientBalanceBefore)).to.equal(PROPOSAL_AMOUNT);

      const treasuryBalance = await treasury.getTreasuryBalance();
      expect(treasuryBalance).to.equal(TREASURY_DEPOSIT.sub(PROPOSAL_AMOUNT));
    });

    it("Should not execute proposal without majority", async function () {
      await treasury.connect(member1).vote(proposalId, true);
      
      await expect(
        treasury.executeTransfer(proposalId)
      ).to.be.revertedWith("Proposal did not pass majority threshold");
    });

    it("Should not execute non-existent proposal", async function () {
      await expect(
        treasury.executeTransfer(999)
      ).to.be.revertedWith("Proposal does not exist");
    });

    it("Should not execute already executed proposal", async function () {
      await treasury.connect(member2).vote(proposalId, true);
      await treasury.connect(member3).vote(proposalId, true);
      await treasury.executeTransfer(proposalId);

      await expect(
        treasury.executeTransfer(proposalId)
      ).to.be.revertedWith("Proposal already executed");
    });

    it("Should not execute proposal with insufficient treasury funds", async function () {
      const largeAmount = TREASURY_DEPOSIT.sub(ethers.utils.parseEther("0.5"));
      await treasury.connect(member1).proposeTransfer(
        recipient.address,
        largeAmount,
        "Large amount proposal"
      );
      
      const proposalId2 = 2;
      await treasury.connect(member2).vote(proposalId2, true);
      await treasury.connect(member3).vote(proposalId2, true);
      await treasury.executeTransfer(proposalId2);

      await treasury.connect(member2).vote(proposalId, true);
      await treasury.connect(member3).vote(proposalId, true);
      
      await expect(
        treasury.executeTransfer(proposalId)
      ).to.be.revertedWith("Insufficient treasury funds");
    });
  });

  describe("Member Management", function () {
    it("Should add new member successfully", async function () {
      const newPower = ethers.BigNumber.from("1500");
      
      await expect(
        treasury.addMember(nonMember.address, newPower)
      ).to.emit(treasury, "VotingPowerUpdated")
       .withArgs(nonMember.address, newPower);

      expect(await treasury.votingPower(nonMember.address)).to.equal(newPower);
      
      const totalPower = initialPowers[0].add(initialPowers[1]).add(initialPowers[2]).add(newPower);
      expect(await treasury.totalVotingPower()).to.equal(totalPower);
    });

    it("Should update voting power successfully", async function () {
      const newPower = ethers.BigNumber.from("5000");
      
      await expect(
        treasury.updateVotingPower(member1.address, newPower)
      ).to.emit(treasury, "VotingPowerUpdated")
       .withArgs(member1.address, newPower);

      expect(await treasury.votingPower(member1.address)).to.equal(newPower);
      
      const totalPower = newPower.add(initialPowers[1]).add(initialPowers[2]);
      expect(await treasury.totalVotingPower()).to.equal(totalPower);
    });

    it("Should not allow non-admin to add members", async function () {
      await expect(
        treasury.connect(member1).addMember(nonMember.address, 1000)
      ).to.be.revertedWith("Only admin can call this function");
    });

    it("Should not allow non-admin to update voting power", async function () {
      await expect(
        treasury.connect(member1).updateVotingPower(member2.address, 5000)
      ).to.be.revertedWith("Only admin can call this function");
    });

    it("Should not add member with zero address", async function () {
      await expect(
        treasury.addMember(ethers.constants.AddressZero, 1000)
      ).to.be.revertedWith("Invalid member address");
    });

    it("Should not add member with zero power", async function () {
      await expect(
        treasury.addMember(nonMember.address, 0)
      ).to.be.revertedWith("Voting power must be greater than 0");
    });

    it("Should not add existing member", async function () {
      await expect(
        treasury.addMember(member1.address, 5000)
      ).to.be.revertedWith("Member already exists");
    });
  });

  describe("View Functions", function () {
    let proposalId;

    beforeEach(async function () {
      await treasury.connect(member1).proposeTransfer(
        recipient.address,
        PROPOSAL_AMOUNT,
        "Test proposal for view functions"
      );
      proposalId = 1;
    });

    it("Should return correct treasury balance", async function () {
      expect(await treasury.getTreasuryBalance()).to.equal(TREASURY_DEPOSIT);
    });

    it("Should check proposal passed status correctly", async function () {
      expect(await treasury.isProposalPassed(proposalId)).to.be.false;

      await treasury.connect(member2).vote(proposalId, true);
      await treasury.connect(member3).vote(proposalId, true);

      expect(await treasury.isProposalPassed(proposalId)).to.be.true;
    });

    it("Should return complete proposal details", async function () {
      const proposal = await treasury.getProposal(proposalId);
      
      expect(proposal.id).to.equal(1);
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(PROPOSAL_AMOUNT);
      expect(proposal.description).to.equal("Test proposal for view functions");
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(0);
      expect(proposal.executed).to.be.false;
      expect(proposal.creationTime).to.be.gt(0);
    });
  });

  describe("Complex Voting Scenarios", function () {
    it("Should handle multiple proposals correctly", async function () {
      for (let i = 0; i < 3; i++) {
        await treasury.connect(member1).proposeTransfer(
          recipient.address,
          ethers.utils.parseEther("0.5"),
          `Proposal ${i + 1}`
        );
      }

      expect(await treasury.proposalCount()).to.equal(3);

      await treasury.connect(member1).vote(1, true);
      await treasury.connect(member2).vote(1, false);
      
      await treasury.connect(member1).vote(2, false);
      await treasury.connect(member2).vote(2, true);
      
      await treasury.connect(member3).vote(3, true);

      const proposal1 = await treasury.getProposal(1);
      const proposal2 = await treasury.getProposal(2);
      const proposal3 = await treasury.getProposal(3);

      expect(proposal1.yesVotes).to.equal(initialPowers[0]);
      expect(proposal1.noVotes).to.equal(initialPowers[1]);
      
      expect(proposal2.yesVotes).to.equal(initialPowers[1]);
      expect(proposal2.noVotes).to.equal(initialPowers[0]);
      
      expect(proposal3.yesVotes).to.equal(initialPowers[2]);
    });

    it("Should require strict majority for execution", async function () {
      await treasury.connect(member1).proposeTransfer(
        recipient.address,
        PROPOSAL_AMOUNT,
        "Majority test"
      );

      await treasury.connect(member1).vote(1, true); // 1000
      await treasury.connect(member2).vote(1, true); // 2000

      expect(await treasury.isProposalPassed(1)).to.be.false;
      
      await expect(
        treasury.executeTransfer(1)
      ).to.be.revertedWith("Proposal did not pass majority threshold");

      await treasury.connect(member3).vote(1, true); // 3000

      expect(await treasury.isProposalPassed(1)).to.be.true;
      
      await expect(
        treasury.executeTransfer(1)
      ).to.emit(treasury, "TransferExecuted");
    });
  });
});