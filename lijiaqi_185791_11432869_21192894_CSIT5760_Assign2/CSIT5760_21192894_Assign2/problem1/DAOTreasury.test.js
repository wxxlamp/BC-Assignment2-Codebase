const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DAOTreasury", function () {
  let DAOTreasury;
  let dao;
  let GovernanceToken;
  let governanceToken;
  let admin, member1, member2, member3, nonMember, recipient;

  beforeEach(async function () {
    [admin, member1, member2, member3, nonMember, recipient] = await ethers.getSigners();

    DAOTreasury = await ethers.getContractFactory("DAOTreasury");
    dao = await DAOTreasury.deploy();
  
    const tokenAddress = await dao.governanceToken();
    GovernanceToken = await ethers.getContractFactory("GovernanceToken");
    governanceToken = GovernanceToken.attach(tokenAddress);
  });

  describe("Deployment and Initialization", function () {
    it("Should set the admin correctly", async function () {
      expect(await dao.admin()).to.equal(admin.address);
    });

    it("Should deploy governance token correctly", async function () {
      expect(await dao.governanceToken()).to.not.equal(ethers.ZeroAddress);
      expect(await governanceToken.name()).to.equal("DAO Token");
      expect(await governanceToken.symbol()).to.equal("DT");
    });

    it("Should allocate initial tokens to admin", async function () {
      const adminBalance = await governanceToken.balanceOf(admin.address);
      expect(adminBalance).to.equal(ethers.parseEther("1000"));
    });
  });

  describe("Token Allocation Functionality", function () {
    it("Should allow admin to allocate tokens", async function () {
      const amount = ethers.parseEther("100");
      
      await expect(dao.connect(admin).allocateTokens(member1.address, amount))
        .to.emit(dao, "TokensAllocated")
        .withArgs(member1.address, amount, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      expect(await governanceToken.balanceOf(member1.address)).to.equal(amount);
    });

    it("Should reject token allocation by non-admin", async function () {
      const amount = ethers.parseEther("100");
      
      await expect(
        dao.connect(member1).allocateTokens(member2.address, amount)
      ).to.be.revertedWith("Only admin can call this function");
    });

    it("Should reject token allocation to zero address", async function () {
      const amount = ethers.parseEther("100");
      
      await expect(
        dao.connect(admin).allocateTokens(ethers.ZeroAddress, amount)
      ).to.be.revertedWith("Invalid member address");
    });

    it("Should reject allocation of zero tokens", async function () {
      await expect(
        dao.connect(admin).allocateTokens(member1.address, 0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });
  });

  describe("Fund Contribution Functionality", function () {
    beforeEach(async function () {
      
      await dao.connect(admin).allocateTokens(member1.address, ethers.parseEther("100"));
    });

    it("Should allow members to contribute funds", async function () {
      const contributionAmount = ethers.parseEther("1.0");
      
      await expect(
        dao.connect(member1).contribute({ value: contributionAmount })
      )
        .to.emit(dao, "ContributionReceived")
        .withArgs(member1.address, contributionAmount, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

  
      const treasuryBalance = await ethers.provider.getBalance(dao.target);
      expect(treasuryBalance).to.equal(contributionAmount);
    });

    it("Should reject fund contribution from non-members", async function () {
      const contributionAmount = ethers.parseEther("1.0");
      
      await expect(
        dao.connect(nonMember).contribute({ value: contributionAmount })
      ).to.be.revertedWith("Only members can call this function");
    });

    it("Should reject zero amount contribution", async function () {
      await expect(
        dao.connect(member1).contribute({ value: 0 })
      ).to.be.revertedWith("Contribution must be greater than 0");
    });
  });

  describe("Proposal Creation Functionality", function () {
    beforeEach(async function () {
    
      await dao.connect(admin).allocateTokens(member1.address, ethers.parseEther("100"));
      

      await dao.connect(member1).contribute({ value: ethers.parseEther("5.0") });
    });

    it("Should allow members to create transfer proposals", async function () {
      const transferAmount = ethers.parseEther("1.0");
      const description = "Fund community project";
      
      await expect(dao.connect(member1).proposeTransfer(recipient.address, transferAmount, description))
        .to.emit(dao, "ProposalCreated")
        .withArgs(0n, member1.address, recipient.address, transferAmount, description, (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      // Verify proposal details
      const proposal = await dao.getProposal(0);
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(transferAmount);
      expect(proposal.description).to.equal(description);
      expect(proposal.executed).to.be.false;
    });

    it("Should reject proposal creation by non-members", async function () {
      const transferAmount = ethers.parseEther("1.0");
      
      await expect(
        dao.connect(nonMember).proposeTransfer(recipient.address, transferAmount, "Test proposal")
      ).to.be.revertedWith("Only members can call this function");
    });

    it("Should reject proposals with zero address recipient", async function () {
      const transferAmount = ethers.parseEther("1.0");
      
      await expect(
        dao.connect(member1).proposeTransfer(ethers.ZeroAddress, transferAmount, "Invalid proposal")
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("Should reject proposals with zero amount", async function () {
      await expect(
        dao.connect(member1).proposeTransfer(recipient.address, 0, "Zero amount proposal")
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should reject proposals exceeding treasury balance", async function () {
      const excessiveAmount = ethers.parseEther("10.0"); 
      
      await expect(
        dao.connect(member1).proposeTransfer(recipient.address, excessiveAmount, "Excessive amount")
      ).to.be.revertedWith("Insufficient treasury balance");
    });
  });

  describe("Voting Functionality", function () {
    let proposalId;

    beforeEach(async function () {
    
      await dao.connect(admin).allocateTokens(member1.address, ethers.parseEther("100"));
      await dao.connect(admin).allocateTokens(member2.address, ethers.parseEther("200"));
      
    
      await dao.connect(member1).contribute({ value: ethers.parseEther("5.0") });
      
   
      await dao.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Community fund");
      proposalId = 0n;
    });

    it("Should allow members to vote", async function () {
      await expect(dao.connect(member1).vote(proposalId, true))
        .to.emit(dao, "Voted")
        .withArgs(proposalId, member1.address, true, ethers.parseEther("100"), (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      const proposal = await dao.getProposal(proposalId);
      expect(proposal.yesVotes).to.equal(ethers.parseEther("100"));
    });

    it("Should allow voting against", async function () {
      await expect(dao.connect(member2).vote(proposalId, false))
        .to.emit(dao, "Voted")
        .withArgs(proposalId, member2.address, false, ethers.parseEther("200"), (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        });

      const proposal = await dao.getProposal(proposalId);
      expect(proposal.noVotes).to.equal(ethers.parseEther("200"));
    });

    it("Should reject voting by non-members", async function () {
      await expect(
        dao.connect(nonMember).vote(proposalId, true)
      ).to.be.revertedWith("No voting power");
    });

    it("Should reject duplicate voting", async function () {
      await dao.connect(member1).vote(proposalId, true);
      
      await expect(
        dao.connect(member1).vote(proposalId, false)
      ).to.be.revertedWith("You have already voted on this proposal");
    });

    it("Should reject voting on invalid proposal ID", async function () {
      await expect(
        dao.connect(member1).vote(999n, true)
      ).to.be.revertedWith("Invalid proposal ID");
    });

    it("Should reject voting on executed proposals", async function () {
   
      const newDAO = await DAOTreasury.deploy();
     
      await newDAO.connect(admin).allocateTokens(member1.address, ethers.parseEther("600"));
      await newDAO.connect(admin).allocateTokens(member2.address, ethers.parseEther("600"));
     
      
      await newDAO.connect(member1).contribute({ value: ethers.parseEther("2.0") });
      await newDAO.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Test proposal");
      

      await newDAO.connect(member1).vote(0n, true); // 600 votes
      await newDAO.connect(member2).vote(0n, true); // 600 votes, total 1200 votes
      
      
      const proposal = await newDAO.getProposal(0n);
      expect(proposal.executed).to.be.true;
      
      // Attempting to vote on executed proposal should fail
      await expect(
        newDAO.connect(member2).vote(0n, true)
      ).to.be.revertedWith("Proposal already executed");
    });
  });

  describe("Proposal Execution Functionality", function () {
    it("Should allow manual execution of passed proposals", async function () {
   
      const newDAO = await DAOTreasury.deploy();
      
      await newDAO.connect(admin).allocateTokens(member1.address, ethers.parseEther("600"));
      await newDAO.connect(admin).allocateTokens(member2.address, ethers.parseEther("600"));
      
      
      await newDAO.connect(member1).contribute({ value: ethers.parseEther("2.0") });
      await newDAO.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Test transfer");
      
      
      await newDAO.connect(member1).vote(0n, true);
      await newDAO.connect(member2).vote(0n, true); 
      
      const proposal = await newDAO.getProposal(0n);
      expect(proposal.executed).to.be.true;
    });

    it("Should reject execution of failed proposals", async function () {
   
      await dao.connect(admin).allocateTokens(member1.address, ethers.parseEther("100"));
      await dao.connect(member1).contribute({ value: ethers.parseEther("2.0") });
      await dao.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Unpassed proposal");
      
      await expect(
        dao.connect(member1).executeTransfer(0n)
      ).to.be.revertedWith("Proposal did not pass majority vote ( > 50%)");
    });

    it("Should reject execution of already executed proposals", async function () {

      const newDAO = await DAOTreasury.deploy();
      
  
      await newDAO.connect(admin).allocateTokens(member1.address, ethers.parseEther("600"));
      await newDAO.connect(admin).allocateTokens(member2.address, ethers.parseEther("600"));
      
      
      await newDAO.connect(member1).contribute({ value: ethers.parseEther("2.0") });
      await newDAO.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Already executed");
    
      await newDAO.connect(member1).vote(0n, true); 
      await newDAO.connect(member2).vote(0n, true); 
   
      let proposal = await newDAO.getProposal(0n);
      expect(proposal.executed).to.be.true;
      
      await expect(
        newDAO.connect(member1).executeTransfer(0n)
      ).to.be.revertedWith("Proposal already executed");
    });


    it("Should reject execution of invalid proposal ID", async function () {
      await expect(
        dao.connect(member1).executeTransfer(999n)
      ).to.be.revertedWith("Invalid proposal ID");
    });
  });

  describe("Proposal Query Functionality", function () {
    let proposalId;

    beforeEach(async function () {
      await dao.connect(admin).allocateTokens(member1.address, ethers.parseEther("100"));
      await dao.connect(member1).contribute({ value: ethers.parseEther("2.0") });
      
      await dao.connect(member1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Test proposal");
      proposalId = 0n;
    });

    it("Should return proposal details correctly", async function () {
      const proposal = await dao.getProposal(proposalId);
      
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.amount).to.equal(ethers.parseEther("1.0"));
      expect(proposal.description).to.equal("Test proposal");
      expect(proposal.yesVotes).to.equal(0);
      expect(proposal.noVotes).to.equal(0);
      expect(proposal.executed).to.be.false;
      expect(proposal.executedAt).to.equal(0);
    });

    it("Should reject query of invalid proposal ID", async function () {
      await expect(dao.getProposal(999n)).to.be.revertedWith("Invalid proposal ID");
    });
  });

  // Integration Tests
  describe("Complete DAO Process Integration Test", function () {
    it("Should complete the full DAO governance process", async function () {
      // Create new DAO instance
      const newDAO = await DAOTreasury.deploy();
      
      // 1. Allocate tokens to multiple members
      await newDAO.connect(admin).allocateTokens(member1.address, ethers.parseEther("400"));
      await newDAO.connect(admin).allocateTokens(member2.address, ethers.parseEther("400"));
      await newDAO.connect(admin).allocateTokens(member3.address, ethers.parseEther("400"));
      // Total supply: 1000 + 400 + 400 + 400 = 2200
      
      // 2. Members contribute funds
      await newDAO.connect(member1).contribute({ value: ethers.parseEther("2.0") });
      
      const initialTreasuryBalance = await ethers.provider.getBalance(newDAO.target);
      expect(initialTreasuryBalance).to.equal(ethers.parseEther("2.0"));

      // 3. Create proposal
      const transferAmount = ethers.parseEther("1.5");
      await newDAO.connect(member1).proposeTransfer(recipient.address, transferAmount, "Community development fund");

      // 4. Multiple members vote - ensure total yes votes exceed half of total supply
      await newDAO.connect(member1).vote(0n, true); // 400 votes
      await newDAO.connect(member2).vote(0n, true); // 400 votes
      await newDAO.connect(member3).vote(0n, true); // 400 votes
     
      
      // 5. Verify proposal auto-execution
      const proposal = await newDAO.getProposal(0n);
      expect(proposal.executed).to.be.true;
      expect(proposal.yesVotes).to.equal(ethers.parseEther("1200"));

      // 6. Verify fund transfer
      const finalTreasuryBalance = await ethers.provider.getBalance(newDAO.target);
      expect(finalTreasuryBalance).to.equal(initialTreasuryBalance - transferAmount);
    });
  });
});