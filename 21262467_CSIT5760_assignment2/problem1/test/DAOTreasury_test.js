const { expect } = require("chai");
const { ethers } = require("hardhat");

// Test suite for DAOTreasury contract: covers unit and integration scenarios
describe("DAOTreasury", function () {
  // Contract instance and test accounts (reinitialized before each test)
  let daoTreasury;
  let deployer;    // Contract deployer (initial DAO member)
  let member1;     // Registered DAO member 1
  let member2;     // Registered DAO member 2
  let nonMember;   // Non-DAO member (for permission tests & proposal recipient)
  
  // Fixed proposal amount: 0.1 ETH (converted to Wei for Solidity compatibility)
  const PROPOSAL_AMOUNT = ethers.utils.parseEther("0.1");

  // Runs before every test case to reset state (avoids code duplication)
  beforeEach(async function () {
    // 1. Get Hardhat's built-in test accounts (first 4 accounts for this suite)
    [deployer, member1, member2, nonMember] = await ethers.getSigners();

    // 2. Deploy DAOTreasury contract (deployer is auto-set as initial member)
    const DAOTreasury = await ethers.getContractFactory("DAOTreasury");
    daoTreasury = await DAOTreasury.deploy();
    await daoTreasury.deployed(); // Wait for deployment to complete

    // 3. Deployer adds member1 and member2 to DAO (enables their proposal/vote rights)
    await daoTreasury.connect(deployer).addMember(member1.address);
    await daoTreasury.connect(deployer).addMember(member2.address);

    // 4. Fund the DAO treasury with 1 ETH (avoids "insufficient balance" during proposal execution)
    await deployer.sendTransaction({
      to: daoTreasury.address,
      value: ethers.utils.parseEther("1.0")
    });
  });

  // ------------------------------ Unit Tests ------------------------------
  // Test 1: Verify initial member setup and non-member permission restriction
  it("should set deployer as initial member and block non-member actions", async function () {
    // Assert deployer is an initial member
    expect(await daoTreasury.isMember(deployer.address)).to.equal(true);
    // Assert nonMember is NOT a member initially
    expect(await daoTreasury.isMember(nonMember.address)).to.equal(false);

    // Assert nonMember cannot add new members (permission check)
    await expect(
      daoTreasury.connect(nonMember).addMember(nonMember.address)
    ).to.be.revertedWith("Only DAO members");
  });

  // Test 2: Verify DAO members can create valid transfer proposals
  it("should allow members to create valid proposals", async function () {
    const recipient = nonMember.address; // Proposal funds go to nonMember
    const proposalDesc = "Fund community clean-up event";

    // Member1 creates a proposal
    const proposeTx = await daoTreasury.connect(member1).proposeTransfer(
      recipient,
      PROPOSAL_AMOUNT,
      proposalDesc
    );

    // Verify ProposalCreated event is emitted with correct parameters
    const proposalId = 0; // First proposal has ID = 0 (auto-increment)
    await expect(proposeTx)
      .to.emit(daoTreasury, "ProposalCreated")
      .withArgs(
        proposalId,
        member1.address, // Proposal initiator
        recipient,       // Funds recipient
        PROPOSAL_AMOUNT  // Proposal amount
      );

    // Verify proposal details BEFORE execution (valid since proposal is unexecuted)
    const proposal = await daoTreasury.getProposal(proposalId);
    expect(proposal.to).to.equal(recipient);
    expect(proposal.amount).to.equal(PROPOSAL_AMOUNT);
    expect(proposal.description).to.equal(proposalDesc);
    expect(proposal.executed).to.equal(false); // Should be unexecuted initially
    expect(proposal.forVotes).to.equal(0);     // No votes yet
  });

  // Test 3: Verify non-members cannot create proposals
  it("should reject proposals from non-members", async function () {
    await expect(
      // Non-member tries to create a proposal (should fail)
      daoTreasury.connect(nonMember).proposeTransfer(
        nonMember.address,
        PROPOSAL_AMOUNT,
        "Invalid non-member proposal"
      )
    ).to.be.revertedWith("Only DAO members");
  });

  // Test 4: Verify members cannot vote multiple times on the same proposal
  it("should block duplicate votes from the same member", async function () {
    // Step 1: Member1 creates a proposal (ID = 0)
    await daoTreasury.connect(member1).proposeTransfer(
      nonMember.address,
      PROPOSAL_AMOUNT,
      "Proposal for duplicate vote test"
    );
    const proposalId = 0;

    // Step 2: Member1 votes "for" once (success)
    await daoTreasury.connect(member1).vote(proposalId, true);

    // Step 3: Member1 tries to vote again (should fail)
    await expect(
      daoTreasury.connect(member1).vote(proposalId, true)
    ).to.be.revertedWith("Already voted");
  });

  // Test 5: Verify unexecuted proposals cannot be re-executed (redundancy check)
  it("should reject execution of already executed proposals", async function () {
    // Step 1: Create and pass a proposal (2 "for" votes)
    await daoTreasury.connect(member1).proposeTransfer(nonMember.address, PROPOSAL_AMOUNT, "Test execution");
    const proposalId = 0;
    await daoTreasury.connect(member1).vote(proposalId, true);
    await daoTreasury.connect(member2).vote(proposalId, true);

    // Step 2: Execute the proposal (first execution succeeds)
    await daoTreasury.connect(member1).executeTransfer(proposalId);

    // Step 3: Try to execute again (should fail)
    await expect(
      daoTreasury.connect(member1).executeTransfer(proposalId)
    ).to.be.revertedWith("Already executed");
  });

  // ------------------------------ Integration Test ------------------------------
  // Test: End-to-end proposal workflow (create → vote → execute → verify funds transfer)
  it("should execute proposal on majority vote and transfer funds", async function () {
    // Step 1: Member1 creates a proposal (recipient = nonMember)
    const recipient = nonMember.address;
    await daoTreasury.connect(member1).proposeTransfer(
      recipient,
      PROPOSAL_AMOUNT,
      "End-to-end workflow test: Fund education initiative"
    );
    const proposalId = 0;

    // Step 2: Members vote (2 "for" votes → majority)
    // Member1 votes "for"
    await expect(daoTreasury.connect(member1).vote(proposalId, true))
      .to.emit(daoTreasury, "Voted")
      .withArgs(proposalId, member1.address, true);
    // Member2 votes "for"
    await expect(daoTreasury.connect(member2).vote(proposalId, true))
      .to.emit(daoTreasury, "Voted")
      .withArgs(proposalId, member2.address, true);

    // Step 3: Verify vote count BEFORE execution (2 for, 0 against)
    const proposalBefore = await daoTreasury.getProposal(proposalId);
    expect(proposalBefore.forVotes).to.equal(2);
    expect(proposalBefore.againstVotes).to.equal(0);

    // Step 4: Record recipient's balance BEFORE execution (for post-execution comparison)
    const recipientBalBefore = await ethers.provider.getBalance(recipient);

    // Step 5: Execute the proposal (triggers funds transfer)
    const executeTx = await daoTreasury.connect(member1).executeTransfer(proposalId);

    // Step 6: Verify TransferExecuted event (proves execution succeeded)
    await expect(executeTx)
      .to.emit(daoTreasury, "TransferExecuted")
      .withArgs(
        proposalId,
        recipient,       // Funds sent to correct address
        PROPOSAL_AMOUNT  // Correct amount transferred
      );

    // Step 7: Verify recipient's balance INCREASES (proves funds were transferred)
    // Use .gte() instead of .equal() to ignore tiny gas fees (Hardhat testnet behavior)
    const recipientBalAfter = await ethers.provider.getBalance(recipient);
    expect(recipientBalAfter).to.be.gte(recipientBalBefore.add(PROPOSAL_AMOUNT));

    // Step 8: Verify proposal can no longer be queried (due to validProposal modifier)
    // This asserts the contract's "no query for executed proposals" logic works
    await expect(
      daoTreasury.getProposal(proposalId)
    ).to.be.revertedWith("Already executed");
  });

  // Test: Verify proposal fails execution if majority is not reached
  it("should reject proposal execution without majority vote", async function () {

    await daoTreasury.connect(member1).proposeTransfer(
      nonMember.address,
      PROPOSAL_AMOUNT,
      "Test: No majority"
    );
    const proposalId = 0;

    await daoTreasury.connect(member1).vote(proposalId, true);  // For
    await daoTreasury.connect(member2).vote(proposalId, false); // Against

    await expect(
      daoTreasury.connect(member1).executeTransfer(proposalId)
    ).to.be.revertedWith("Majority not reached");
  });
});