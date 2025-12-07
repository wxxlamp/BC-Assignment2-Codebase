const MultiSigEscrow = artifacts.require("MultiSigEscrow");
const BN = web3.utils.BN;

contract("MultiSigEscrow", (accounts) => {
  let escrow; // Contract instance
  

  const buyer = accounts[0];      // Buyer deposits funds
  const seller = accounts[1];     // Seller receives funds
  const mediator = accounts[2];   // Mediator approves/rejects
  const outsider = accounts[3];   // Non-participant
  
  const depositValue = web3.utils.toWei('5', 'ether'); // 5 ETH deposit


  beforeEach(async () => {
    escrow = await MultiSigEscrow.new(buyer, seller, mediator);
  });

  // ========== Test 01: Constructor Initialization ==========
  // Purpose: Verify contract initializes with correct participants
  // Expected: Status should be "Pending" initially
  it("Test 01: Constructor Initialization", async () => {
    const status = await escrow.getEscrowStatus();
    assert.equal(status, "Pending", "Initial status should be Pending");
  });

  // ========== Test 02: Constructor Validation - Zero Address ==========
  // Purpose: Verify constructor rejects zero addresses
  // Expected: Deployment should fail with zero address error
  it("Test 02: Constructor Validation - Zero Address", async () => {
    try {
      await MultiSigEscrow.new(buyer, seller, "0x0000000000000000000000000000000000000000");
      assert.fail("Should reject zero address");
    } catch (error) {
      assert.include(error.message, "Empty address is not allowed", "Should show zero address error");
    }
  });

  // ========== Test 03: Constructor Validation - Duplicate Address ==========
  // Purpose: Verify constructor requires three different addresses
  // Expected: Deployment should fail with duplicate address error
  it("Test 03: Constructor Validation - Duplicate Address", async () => {
    try {
      await MultiSigEscrow.new(buyer, buyer, mediator); // buyer used twice
      assert.fail("Should reject duplicate addresses");
    } catch (error) {
      assert.include(error.message, "Three different address for each role required", "Should show duplicate error");
    }
  });

  // ========== Test 04: Buyer Deposits Funds ==========
  // Purpose: Verify buyer can deposit funds to escrow
  // Expected: Funds deposited, FundsDeposited event emitted
  it("Test 04: Buyer Deposits Funds", async () => {
    const tx = await escrow.deposit({ from: buyer, value: depositValue });
    
    // Verify FundsDeposited event
    assert.equal(tx.logs[0].event, "FundsDeposited", "Should emit FundsDeposited event");
    assert.equal(tx.logs[0].args.from, buyer, "Event should show buyer as depositor");
    assert.equal(tx.logs[0].args.amount.toString(), depositValue, "Event should show correct amount");
    
    // Verify contract balance
    const balance = await web3.eth.getBalance(escrow.address);
    assert.equal(balance.toString(), depositValue, "Contract should hold 5 ETH");
    
    // Status should remain Pending until approvals
    const status = await escrow.getEscrowStatus();
    assert.equal(status, "Pending", "Status should be Pending after deposit");
  });

  // ========== Test 05: Non-Buyer Access Control for Deposit ==========
  // Purpose: Verify deposit access control
  // Expected: Non-buyer deposit should be rejected
  it("Test 05: Non-Buyer Access Control for Deposit", async () => {
    try {
      await escrow.deposit({ from: seller, value: depositValue });
      assert.fail("Should reject non-buyer deposit");
    } catch (error) {
      assert.include(error.message, "Only buyer can deposit", "Should show buyer-only error");
    }
  });

  // ========== Test 06: Re-Deposit Prevention ==========
  // Purpose: Verify single deposit restriction
  // Expected: Second deposit should be rejected
  it("Test 06: Re-Deposit Prevention", async () => {
    // First deposit succeeds
    await escrow.deposit({ from: buyer, value: depositValue });
    
    // Second deposit should fail
    try {
      await escrow.deposit({ from: buyer, value: depositValue });
      assert.fail("Should reject second deposit");
    } catch (error) {
      assert.include(error.message, "Deposit already made", "Should show already deposited error");
    }
  });

  // ========== Test 07: Reject Zero Value Deposit ==========
  // Purpose: Verify deposit validation
  // Expected: Zero value deposit should be rejected
  it("Test 07: Reject Zero Value Deposit", async () => {
    try {
      await escrow.deposit({ from: buyer, value: 0 });
      assert.fail("Should reject zero deposit");
    } catch (error) {
      assert.include(error.message, "Insufficient Balance", "Should show insufficient balance error");
    }
  });

  // ========== Test 08: Buyer Approves Release ==========
  // Purpose: Verify buyer can approve fund release
  // Expected: Approval count increases, event emitted
  it("Test 08: Buyer Approves Release", async () => {
    // Setup: buyer deposits funds
    await escrow.deposit({ from: buyer, value: depositValue });
    
    // Buyer approves release
    const tx = await escrow.approveRelease({ from: buyer });
    
    // Verify ApprovalReceived event
    assert.equal(tx.logs[0].event, "ApprovalReceived", "Should emit ApprovalReceived event");
    assert.equal(tx.logs[0].args.from, buyer, "Event should show buyer as approver");
    assert.equal(tx.logs[0].args.totalApprovals.toNumber(), 1, "Total approvals should be 1");
    
    // Status should still be Pending (need 2 approvals)
    const status = await escrow.getEscrowStatus();
    assert.equal(status, "Pending", "Status should be Pending with 1 approval");
  });

  // ========== Test 09: Seller Approves Release ==========
  // Purpose: Verify seller can approve fund release
  // Expected: Approval recorded correctly
  it("Test 09: Seller Approves Release", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    
    const tx = await escrow.approveRelease({ from: seller });
    
    assert.equal(tx.logs[0].args.totalApprovals.toNumber(), 1, "Total approvals should be 1");
  });

  // ========== Test 10: Two Approvals Change Status ==========
  // Purpose: Verify status changes to "Approved" with 2 approvals
  // Expected: Status becomes "Approved" after 2nd approval
  it("Test 10: Two Approvals Change Status", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    
    // First approval (buyer)
    await escrow.approveRelease({ from: buyer });
    let status = await escrow.getEscrowStatus();
    assert.equal(status, "Pending", "Status should be Pending with 1 approval");
    
    // Second approval (seller)
    await escrow.approveRelease({ from: seller });
    status = await escrow.getEscrowStatus();
    assert.equal(status, "Approved", "Status should be Approved with 2 approvals");
  });

  // ========== Test 11: Mediator Approval Works ==========
  // Purpose: Verify mediator can approve as third party
  // Expected: Mediator approval counted correctly
  it("Test 11: Mediator Approves Release", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    
    // Buyer and mediator approve (2 approvals)
    await escrow.approveRelease({ from: buyer });
    await escrow.approveRelease({ from: mediator });
    
    const status = await escrow.getEscrowStatus();
    assert.equal(status, "Approved", "Status should be Approved with buyer+mediator approval");
  });

  // ========== Test 12: Non-Participant Access Control for Approval ==========
  // Purpose: Verify approval access control
  // Expected: Outsider approval should be rejected
  it("Test 12: Non-Participant Access Control for Approval", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    
    try {
      await escrow.approveRelease({ from: outsider });
      assert.fail("Should reject non-participant approval");
    } catch (error) {
      assert.include(error.message, "Not a participant", "Should show participant-only error");
    }
  });

  // ========== Test 13: Double Approval Prevention ==========
  // Purpose: Verify each participant can only approve once
  // Expected: Second approval from same participant should fail
  it("Test 13: Double Approval Prevention", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    
    // First approval succeeds
    await escrow.approveRelease({ from: buyer });
    
    // Second approval from same person fails
    try {
      await escrow.approveRelease({ from: buyer });
      assert.fail("Should reject double approval");
    } catch (error) {
      assert.include(error.message, "Already approved", "Should show already approved error");
    }
  });

  // ========== Test 14: Cannot Approve Without Deposit ==========
  // Purpose: Verify approval requires funds in escrow
  // Expected: Approval should fail if no deposit made
  it("Test 14: Cannot Approve Without Deposit", async () => {
    try {
      await escrow.approveRelease({ from: buyer });
      assert.fail("Should reject approval without deposit");
    } catch (error) {
      assert.include(error.message, "No funds in escrow yet", "Should show no funds error");
    }
  });

  // ========== Test 15: Finalize Release with 2 Approvals ==========
  // Purpose: Verify funds are released to seller after 2 approvals
  // Expected: Seller receives funds, status becomes "Funds Released"
  it("Test 15: Finalize Release with 2 Approvals", async () => {
    const depositValue = web3.utils.toWei('5', 'ether');

    // deploy contract and deposit
    const escrow = await MultiSigEscrow.new(buyer, seller, mediator);
    await escrow.deposit({ from: buyer, value: depositValue });

    // For example, buyer + mediator approve
    await escrow.approveRelease({ from: buyer });
    await escrow.approveRelease({ from: mediator });

    // Record seller's initial balance
    const sellerInitial = new BN(await web3.eth.getBalance(seller));

    // Finalize by any participant (usually mediator / seller)
    const tx = await escrow.finalizeRelease({ from: seller });

    // Get actual gas used
    const txReceipt = await web3.eth.getTransaction(tx.tx);
    const gasUsed = new BN(tx.receipt.gasUsed);
    const gasPrice = new BN(txReceipt.gasPrice);
    const gasCost = gasUsed.mul(gasPrice);

    const sellerFinal = new BN(await web3.eth.getBalance(seller));

    // sellerFinal = sellerInitial - gasCost + depositValue
    const expectedFinal = sellerInitial.sub(gasCost).add(new BN(depositValue));

    // Allow 1 wei difference
    const diff = sellerFinal.sub(expectedFinal).abs();
  assert(
    diff.lte(new BN('1')),
    "Seller should receive 5 ETH (final balance mismatch)"
  );
});

  // ========== Test 16: Cannot Finalize Without Enough Approvals ==========
  // Purpose: Verify finalization requires 2 approvals
  // Expected: Finalization should fail with only 1 approval
  it("Test 16: Cannot Finalize Without Enough Approvals", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    
    // Only 1 approval
    await escrow.approveRelease({ from: buyer });
    
    try {
      await escrow.finalizeRelease();
      assert.fail("Should reject finalization without 2 approvals");
    } catch (error) {
      assert.include(error.message, "Not enough approvals", "Should show insufficient approvals error");
    }
  });

  // ========== Test 17: Cannot Finalize Without Deposit ==========
  // Purpose: Verify finalization requires funds in escrow
  // Expected: Finalization should fail if no deposit
  it("Test 17: Cannot Finalize Without Deposit", async () => {
    try {
      await escrow.finalizeRelease();
      assert.fail("Should reject finalization without deposit");
    } catch (error) {
      assert.include(error.message, "No funds to release", "Should show no funds error");
    }
  });

  // ========== Test 18: Cannot Finalize Twice ==========
  // Purpose: Verify funds can only be released once
  // Expected: Second finalization should fail
  it("Test 18: Cannot Finalize Twice", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    await escrow.approveRelease({ from: buyer });
    await escrow.approveRelease({ from: seller });
    
    // First finalization succeeds
    await escrow.finalizeRelease();
    
    // Second finalization should fail
    try {
      await escrow.finalizeRelease();
      assert.fail("Should reject double finalization");
    } catch (error) {
      assert.include(error.message, "Transfer Finalized", "Should show already finalized error");
    }
  });

  // ========== Test 19: Cannot Approve After Finalization ==========
  // Purpose: Verify no approvals allowed after release
  // Expected: Approval should fail after funds released
  it("Test 19: Cannot Approve After Finalization", async () => {
    await escrow.deposit({ from: buyer, value: depositValue });
    await escrow.approveRelease({ from: buyer });
    await escrow.approveRelease({ from: seller });
    await escrow.finalizeRelease();
    
    // Try to approve after finalization
    try {
      await escrow.approveRelease({ from: mediator });
      assert.fail("Should reject approval after finalization");
    } catch (error) {
      assert.include(error.message, "Already finalized", "Should show finalized error");
    }
  });
});
