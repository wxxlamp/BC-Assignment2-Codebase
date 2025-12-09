const EnergyCreditTrading = artifacts.require("EnergyCreditTrading");


contract("EnergyCreditTrading", (accounts) => {
  let ect; // Contract instance
  
  // Assign test accounts to specific roles
  const admin = accounts[0];       // Admin account (Deployer)
  const producer1 = accounts[1];   // First producer
  const producer2 = accounts[2];   // Second producer
  const user1 = accounts[3];       // Normal user 1
  const user2 = accounts[4];       // Normal user 2
  const user3 = accounts[5];       // Normal user 3
  
  const INITIAL_PRICE = 10;        // 10 wei per credit


  beforeEach(async () => {
    ect = await EnergyCreditTrading.new(INITIAL_PRICE, { from: admin });
  });

  // ========== Test 01: Constructor Initialization ==========
  // Purpose: Verify contract initializes with correct price
  // Expected: Initial price should match constructor parameter
  it("Test 01: Constructor Initialization", async () => {
    const summary = await ect.getMarketSummary();
    
    assert.equal(summary.Price.toNumber(), INITIAL_PRICE, "Initial price should be 10 wei");
    assert.equal(summary.OverallSupply.toNumber(), 0, "Initial supply should be 0");
    assert.equal(summary.TotalRedeemed.toNumber(), 0, "Initial total redeemed should be 0");
  });

  // ========== Test 02: Admin Access Only for Producer Registration ==========
  // Purpose: Verify only admin can register producers
  // Expected: Admin successfully registers producer
  it("Test 02: Admin Access Only for Producer Registration ", async () => {
    await ect.registerProducer(producer1, { from: admin });
    
    // Verify producer can now mint credits (only producers can mint)
    await ect.mintCredits(100, { from: producer1 });
    const balance = await ect.getCreditBalance(producer1);
    
    assert.equal(balance.toNumber(), 100, "Producer should have 100 credits after minting");
  });

  // ========== Test 03: Non-Admin Access Control for Producer Registration Function ==========
  // Purpose: Verify access control for registerProducer
  // Expected: Non-admin account should be rejected
  it("Test 03: Non-Admin Access Control for Producer Registration", async () => {
    try {
      await ect.registerProducer(producer1, { from: user1 });
      assert.fail("Should reject non-admin");
    } catch (error) {
      assert.include(error.message, "Not admin", "Should show admin-only error");
    }
  });

  // ========== Test 04: Producer Minting ==========
  // Purpose: Verify producer can mint credits and supply increases
  // Expected: Producer balance and overall supply both increase
  it("Test 04: Producer Minting", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(500, { from: producer1 });
    
    const balance = await ect.getCreditBalance(producer1);
    const summary = await ect.getMarketSummary();
    
    assert.equal(balance.toNumber(), 500, "Producer should have 500 credits");
    assert.equal(summary.OverallSupply.toNumber(), 500, "Overall supply should be 500");
  });

  // ========== Test 05: Non-Producer Access Control for Minting Function ==========
  // Purpose: Verify only registered producers can mint
  // Expected: Normal user should be rejected
  it("Test 05: Non-Producer Access Control for Minting", async () => {
    try {
      await ect.mintCredits(100, { from: user1 });
      assert.fail("Should reject non-producer");
    } catch (error) {
      assert.include(error.message, "Not a producer", "Should show producer-only error");
    }
  });

  // ========== Test 06: User Buying Credits ==========
  // Purpose: Verify users can buy credits with correct payment
  // Expected: User balance increases, supply decreases
  it("Test 06: User Buying Credits", async () => {
    // Setup: Producer mints 1000 credits
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    
    // User buys 50 credits (cost = 50 * 10 = 500 wei)
    await ect.buyCredits(50, { from: user1, value: 500 });
    
    const userBalance = await ect.getCreditBalance(user1);
    const summary = await ect.getMarketSummary();
    
    assert.equal(userBalance.toNumber(), 50, "User should have 50 credits");
    assert.equal(summary.OverallSupply.toNumber(), 950, "Supply should decrease to 950");
  });

  // ========== Test 07: Buy Credits with Incorrect Payment ==========
  // Purpose: Verify payment validation
  // Expected: Transaction reverts if payment doesn't match cost
  it("Test 07: Buy Credits with Incorrect Payment", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    
    try {
      // Try to buy 50 credits but send wrong amount (400 instead of 500)
      await ect.buyCredits(50, { from: user1, value: 400 });
      assert.fail("Should reject incorrect payment");
    } catch (error) {
      assert.include(error.message, "Incorrect Ether value", "Should show payment error");
    }
  });

  // ========== Test 08: Admin Access Control for Buying Credits Function ==========
  // Purpose: Verify admin is restricted from buying
  // Expected: Admin purchase should be rejected
  it("Test 08: Admin Access Control for Buying Credits Function", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    
    try {
      await ect.buyCredits(10, { from: admin, value: 100 });
      assert.fail("Should reject admin purchase");
    } catch (error) {
      assert.include(error.message, "Admin account cannot buy", "Should show admin restriction");
    }
  });

  // ========== Test 09: Producer Access Control for Buying Credits Function ==========
  // Purpose: Verify producers cannot buy credits
  // Expected: Producer purchase should be rejected
  it("Test 09: Producer Access Control for Buying Credits Function", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    
    try {
      await ect.buyCredits(10, { from: producer1, value: 100 });
      assert.fail("Should reject producer purchase");
    } catch (error) {
      assert.include(error.message, "Producer cannot buy", "Should show producer restriction");
    }
  });

  // ========== Test 10: Transfer Credits Between Users ==========
  // Purpose: Verify credit transfer functionality
  // Expected: Credits transferred from sender to receiver
  it("Test 10: Transfer Credits Between Users", async () => {
    // Setup: user1 buys 100 credits
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    await ect.buyCredits(100, { from: user1, value: 1000 });
    
    // user1 transfers 30 credits to user2
    await ect.transferCredits(user2, 30, { from: user1 });
    
    const user1Balance = await ect.getCreditBalance(user1);
    const user2Balance = await ect.getCreditBalance(user2);
    
    assert.equal(user1Balance.toNumber(), 70, "User1 should have 70 credits left");
    assert.equal(user2Balance.toNumber(), 30, "User2 should receive 30 credits");
  });

  // ========== Test 11: Transfer with Insufficient Balance ==========
  // Purpose: Verify transfer validation
  // Expected: Transfer should fail if insufficient credits
  it("Test 11: Transfer with Insufficient Balance", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    await ect.buyCredits(50, { from: user1, value: 500 });
    
    try {
      // Try to transfer more than owned (100 > 50)
      await ect.transferCredits(user2, 100, { from: user1 });
      assert.fail("Should reject insufficient balance transfer");
    } catch (error) {
      assert.include(error.message, "Insufficient credits", "Should show balance error");
    }
  });

  // ========== Test 12: Admin Access Control for Transfer Function ==========
  // Purpose: Verify transfer restrictions
  // Expected: Transfer to admin should be rejected
  it("Test 12: Admin Access Control for Transfer Function", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    await ect.buyCredits(50, { from: user1, value: 500 });
    
    try {
      await ect.transferCredits(admin, 10, { from: user1 });
      assert.fail("Should reject transfer to admin");
    } catch (error) {
      assert.include(error.message, "Cannot transfer to an admin", "Should show admin restriction");
    }
  });

  // ========== Test 13: Producer Access Control for Transfer Function ==========
  // Purpose: Verify transfer restrictions
  // Expected: Transfer to producer should be rejected
  it("Test 13: Producer Access Control for Transfer Function", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    await ect.buyCredits(50, { from: user1, value: 500 });
    
    try {
      await ect.transferCredits(producer1, 10, { from: user1 });
      assert.fail("Should reject transfer to producer");
    } catch (error) {
      assert.include(error.message, "Cannot transfer to a producer", "Should show producer restriction");
    }
  });

  // ========== Test 14: Redeem Credits ==========
  // Purpose: Verify credit redemption functionality
  // Expected: User balance decreases, total redeemed increases
  it("Test 14: Redeem Credits", async () => {
    await ect.registerProducer(producer1, { from: admin });
    await ect.mintCredits(1000, { from: producer1 });
    await ect.buyCredits(100, { from: user1, value: 1000 });
    
    // User redeems 40 credits
    await ect.redeemCredits(40, { from: user1 });
    
    const userBalance = await ect.getCreditBalance(user1);
    const summary = await ect.getMarketSummary();
    
    assert.equal(userBalance.toNumber(), 60, "User should have 60 credits left");
    assert.equal(summary.TotalRedeemed.toNumber(), 40, "Total redeemed should be 40");
  });

  // ========== Test 15: Admin Only for Price Update Function ==========
  // Purpose: Verify price update functionality
  // Expected: Admin can successfully update price
  it("Test 15: Admin Only for Price Update Function", async () => {
    await ect.setPrice(20, { from: admin });
    
    const summary = await ect.getMarketSummary();
    assert.equal(summary.Price.toNumber(), 20, "Price should update to 20 wei");
  });

  // ========== Test 16: Non-Admin Access Control for Price Update Function ==========
  // Purpose: Verify price update access control
  // Expected: Non-admin should be rejected
  it("Test 16: Non-Admin Access Control for Price Update Function   ", async () => {
    try {
      await ect.setPrice(20, { from: user1 });
      assert.fail("Should reject non-admin price change");
    } catch (error) {
      assert.include(error.message, "Not admin", "Should show admin-only error");
    }
  });
});
