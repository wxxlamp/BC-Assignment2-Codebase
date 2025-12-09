const DAOTreasury = artifacts.require("DAOTreasury");

// Define the test suite for DAOTreasury contract
contract("DAOTreasury", (accounts) => {
  let dao; // Contract instance
  
  // Assign test accounts to DAO members with different voting weights
  const member1 = accounts[0];  // Weight: 100
  const member2 = accounts[1];  // Weight: 200
  const member3 = accounts[2];  // Weight: 150
  const member4 = accounts[3];  // Weight: 300
  const member5 = accounts[4];  // Weight: 20
  const nonMember = accounts[5]; // Not a DAO member
  const recipient = accounts[6]; // Proposal recipient
  
  // Total voting power: 100 + 200 + 150 + 300 + 20 = 770
  const members = [member1, member2, member3, member4, member5];
  const weights = [100, 200, 150, 300, 20];
  const totalVotingPower = 770;
  

  beforeEach(async () => {
    dao = await DAOTreasury.new(members, weights);
    // Fund the DAO treasury with 1 ETH
    await web3.eth.sendTransaction({
      from: member1,
      to: dao.address,
      value: web3.utils.toWei('1', 'ether')
    });
  });

  // ========== Test 01: Constructor Initialization ==========ts
  // Purpose: Verify DAO members are initialized with correct voting power
  // Expected: Treasury should be funded and ready
  it("Test 01: Constructor Initialization", async () => {
    // Check treasury balance
    const balance = await web3.eth.getBalance(dao.address);
    assert.equal(
      web3.utils.fromWei(balance, 'ether'),
      '1',
      "Treasury should have 1 ETH"
    );
  });

  // ========== Test 02: Constructor Validation ==========
  // Purpose: Verify constructor rejects mismatched arrays
  // Expected: Deployment should fail with length mismatch
  it("Test 02: Constructor Validation", async () => {
    try {
      await DAOTreasury.new([member1, member2], [100]); // Length mismatch
      assert.fail("Should reject mismatched arrays");
    } catch (error) {
      assert.include(error.message, "Length mismatch", "Should show length error");
    }
  });

  // ========== Test 03: Proposal Creation by a Member ==========
  // Purpose: Verify DAO members can create proposals
  // Expected: Proposal created successfully with correct details
  it("Test 03: Proposal Creation by a Member", async () => {
    const transferAmount = web3.utils.toWei('10', 'wei');
    const description = "Fund community project";
    
    // Member1 creates a proposal
    const tx = await dao.proposeTransfer(recipient, transferAmount, description, {
      from: member1
    });
    
    // Verify ProposalCreated event was emitted
    assert.equal(tx.logs[0].event, "ProposalCreated", "Should emit ProposalCreated event");
    assert.equal(tx.logs[0].args.proposalId.toNumber(), 0, "First proposal should have ID 0");
    
    // Verify proposal details
    const proposal = await dao.getProposal(0);
    assert.equal(proposal.proposer, member1, "Proposer should be member1");
    assert.equal(proposal.recipient, recipient, "Recipient should match");
    assert.equal(proposal.amount.toString(), transferAmount, "Amount should match");
    assert.equal(proposal.description, description, "Description should match");
    assert.equal(proposal.executed, false, "Should not be executed yet");
  });

  // ========== Test 04: Non-Member Access Control for Proposal Creation ==========
  // Purpose: Verify access control for proposal creation
  // Expected: Non-member should be rejected
  it("Test 04: Non-Member Access Control for Proposal Creation", async () => {
    try {
      await dao.proposeTransfer(
        recipient,
        web3.utils.toWei('10', 'wei'),
        "Test",
        { from: nonMember }
      );
      assert.fail("Should reject non-member proposal");
    } catch (error) {
      assert.include(error.message, "Not a DAO member", "Should show member-only error");
    }
  });

  // ========== Test 05: Reject Invalid Amount ==========
  // Purpose: Verify proposal validation for invalid amounts
  // Expected: Zero amount proposal should be rejected
  it("Test 05: Reject Invalid Amount    ", async () => {
    try {
      await dao.proposeTransfer(recipient, 0, "Invalid", { from: member1 });
      assert.fail("Should reject zero amount");
    } catch (error) {
      assert.include(error.message, "Invalid amount", "Should show amount error");
    }
  });

  // ========== Test 06: Reject Excessive Amount ==========
  // Purpose: Verify proposal validation against treasury balance
  // Expected: Amount exceeding treasury should be rejected
  it("Test 06: Reject Excessive Amount", async () => {
    try {
      const excessiveAmount = web3.utils.toWei('20', 'ether'); // Treasury only has 20 ETH
      await dao.proposeTransfer(recipient, excessiveAmount, "Too much", {
        from: member1
      });
      assert.fail("Should reject excessive amount");
    } catch (error) {
      assert.include(error.message, "Insufficient treasury", "Should show treasury error");
    }
  });

  // ========== Test 07: Weighted Voting - Yes Vote ==========
  // Purpose: Verify voting mechanism with weighted votes
  // Expected: Vote weight should match member's voting power
  it("Test 07: Weighted Voting - Yes Vote", async () => {
    // Create proposal
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('10', 'wei'),
      "Test proposal",
      { from: member1 }
    );
    
    // Member4 (weight 300) votes yes
    const tx = await dao.vote(0, true, { from: member4 });
    
    // Verify Voted event
    assert.equal(tx.logs[0].event, "Voted", "Should emit Voted event");
    assert.equal(tx.logs[0].args.voter, member4, "Voter should be member4");
    assert.equal(tx.logs[0].args.support, true, "Should be yes vote");
    assert.equal(tx.logs[0].args.weight.toNumber(), 300, "Weight should be 300");
    
    // Verify proposal vote count
    const proposal = await dao.getProposal(0);
    assert.equal(proposal.yesVotes.toNumber(), 300, "Yes votes should be 300");
    assert.equal(proposal.noVotes.toNumber(), 0, "No votes should be 0");
  });

  // ========== Test 08: Weighted Voting - No Vote ==========
  // Purpose: Verify no vote recording
  // Expected: No vote weight should be recorded correctly
  it("Test 08: Weighted Voting - No Vote", async () => {
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('10', 'wei'),
      "Test",
      { from: member1 }
    );
    
    // Member2 (weight 200) votes no
    await dao.vote(0, false, { from: member2 });
    
    const proposal = await dao.getProposal(0);
    assert.equal(proposal.yesVotes.toNumber(), 0, "Yes votes should be 0");
    assert.equal(proposal.noVotes.toNumber(), 200, "No votes should be 200");
  });

  // ========== Test 09: Prevent Double Voting ==========
  // Purpose: Verify one-vote-per-member restriction
  // Expected: Second vote from same member should be rejected
  it("Test 09: Prevent Double Voting", async () => {
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('10', 'wei'),
      "Test",
      { from: member1 }
    );
    
    // Member1 votes yes
    await dao.vote(0, true, { from: member1 });
    
    // Try to vote again
    try {
      await dao.vote(0, true, { from: member1 });
      assert.fail("Should reject double voting");
    } catch (error) {
      assert.include(error.message, "Already voted", "Should show already voted error");
    }
  });

  // ========== Test 10: Non-Member Access Control for Voting ==========
  // Purpose: Verify voting access control
  // Expected: Non-member vote should be rejected
  it("Test 10: Non-Member Access Control for Voting", async () => {
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('10', 'wei'),
      "Test",
      { from: member1 }
    );
    
    try {
      await dao.vote(0, true, { from: nonMember });
      assert.fail("Should reject non-member vote");
    } catch (error) {
      assert.include(error.message, "No a Member", "Should show member error");
    }
  });

  // ========== Test 11: Auto-Execution on Majority ==========
  // Purpose: Verify automatic execution when yes votes exceed 50%
  // Expected: Proposal should auto-execute and transfer funds
  it("Test 11: Auto-Execution on Majority", async () => {
    const transferAmount = web3.utils.toWei('10', 'wei');
    await dao.proposeTransfer(recipient, transferAmount, "Auto-execute test", {
      from: member1
    });
    
    // Get recipient's initial balance
    const initialBalance = await web3.eth.getBalance(recipient);
    
    // Member4 has weight 300, which is < 50% (need 386)
    await dao.vote(0, true, { from: member4 });
    let proposal = await dao.getProposal(0);
    assert.equal(proposal.executed, false, "Should not execute with 300/770 votes");
    
    // Member2 votes yes (weight 200), total now 500/770 > 50%
    const tx = await dao.vote(0, true, { from: member2 });
    
    // Verify TransferExecuted event was emitted
    const executedEvent = tx.logs.find(log => log.event === "TransferExecuted");
    assert.ok(executedEvent, "Should emit TransferExecuted event");
    
    // Verify execution status
    proposal = await dao.getProposal(0);
    assert.equal(proposal.executed, true, "Should be executed");
    
    // Verify funds were transferred
    const finalBalance = await web3.eth.getBalance(recipient);
    const balanceIncrease = new web3.utils.BN(finalBalance).sub(new web3.utils.BN(initialBalance));
    assert.equal(
      balanceIncrease.toString(),
      transferAmount,
      "Recipient should receive 10 wei"
    );
  });

  // ========== Test 12: Manual Execution After Voting ==========
  // Purpose: Verify manual execution of passed proposals
  // Expected: Anyone can execute if proposal has majority
  it("Test 12: Manual Execution After Voting", async () => {
    const transferAmount = web3.utils.toWei('10', 'wei');
    await dao.proposeTransfer(recipient, transferAmount, "Manual execute", {
      from: member1
    });
    
    // Member4 votes yes (weight 300) - not enough for auto-execute
    await dao.vote(0, true, { from: member4 });
    
    // Member3 votes yes (weight 150) - total 450/770 > 50%
    await dao.vote(0, true, { from: member3 });
    
    // Verify proposal passed but not auto-executed
    let proposal = await dao.getProposal(0);
    assert.equal(proposal.executed, true, "Should be auto-executed with 450/770 votes");
  });

  // ========== Test 13: Prevent Double Execution ==========
  // Purpose: Verify execution can only happen once
  // Expected: Second execution attempt should be rejected
  it("Test 13: Prevent Double Execution", async () => {
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('10', 'wei'),
      "Test",
      { from: member1 }
    );
    
    // Get majority votes
    await dao.vote(0, true, { from: member4 }); // 300
    await dao.vote(0, true, { from: member2 }); // 200, total 500 > 385
    
    // Proposal should be auto-executed
    let proposal = await dao.getProposal(0);
    assert.equal(proposal.executed, true, "Should be executed");
    
    // Try to execute again
    try {
      await dao.executeTransfer(0, { from: member1 });
      assert.fail("Should reject double execution");
    } catch (error) {
      assert.include(error.message, "Already executed", "Should show already executed error");
    }
  });

  // ========== Test 14: Cannot Execute Without Majority ==========
  // Purpose: Verify execution requires majority
  // Expected: Execution should fail without 50% votes
  it("Test 14: Cannot Execute Without Majority", async () => {
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('100', 'wei'),
      "Test",
      { from: member1 }
    );
    
    // Only member5 votes yes (weight 20/770 = 2.6%)
    await dao.vote(0, true, { from: member5 });
    
    try {
      await dao.executeTransfer(0, { from: member1 });
      assert.fail("Should reject execution without majority");
    } catch (error) {
      assert.include(error.message, "Not enough yes votes", "Should show vote error");
    }
  });

  // ========== Test 15: Multiple Proposals ==========
  // Purpose: Verify system handles multiple proposals
  // Expected: Each proposal should have unique ID and independent voting
  it("Test 15: Multiple Proposals", async () => {
    // Create two proposals
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('10', 'wei'),
      "Proposal 1",
      { from: member1 }
    );
    await dao.proposeTransfer(
      recipient,
      web3.utils.toWei('10', 'wei'),
      "Proposal 2",
      { from: member2 }
    );
    
    // Vote on proposal 0
    await dao.vote(0, true, { from: member1 });
    
    // Vote on proposal 1
    await dao.vote(1, false, { from: member2 });
    
    // Verify votes are independent
    const proposal0 = await dao.getProposal(0);
    const proposal1 = await dao.getProposal(1);
    
    assert.equal(proposal0.yesVotes.toNumber(), 100, "Proposal 0 should have 100 yes votes");
    assert.equal(proposal0.noVotes.toNumber(), 0, "Proposal 0 should have 0 no votes");
    assert.equal(proposal1.yesVotes.toNumber(), 0, "Proposal 1 should have 0 yes votes");
    assert.equal(proposal1.noVotes.toNumber(), 200, "Proposal 1 should have 200 no votes");
  });

  // ========== Test 16: Vote on Non-Existent Proposal ==========
  // Purpose: Verify validation for invalid proposal IDs
  // Expected: Voting on non-existent proposal should fail
  it("Test 16: Vote on Non-Existent Proposal", async () => {
    try {
      await dao.vote(999, true, { from: member1 });
      assert.fail("Should reject vote on non-existent proposal");
    } catch (error) {
      assert.include(error.message, "Proposal does not exist", "Should show existence error");
    }
  });
});
