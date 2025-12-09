const SupplyChainWithIncentives = artifacts.require("SupplyChainWithIncentives");

contract("SupplyChainWithIncentives", (accounts) => {
  let sc;
  const manufacturer = accounts[0];
  const distributor = accounts[1];
  const retailer = accounts[2];
  const outsider = accounts[3];

  beforeEach(async () => {
    sc = await SupplyChainWithIncentives.new(manufacturer, distributor, retailer);
  });

  // ========== Test 01: Initial State Verification ==========
  // Purpose: Verification of initial state of all roles and reward balances.
  // Expected: All three roles should have initial reward of 0

  it("Test 01: Initial State Verification", async () => {
    const manReward = await sc.getRewardBalance(manufacturer);
    const disReward = await sc.getRewardBalance(distributor);
    const retReward = await sc.getRewardBalance(retailer);
    
    assert.equal(manReward.toNumber(), 0, "Manufacturer initial reward should be 0");
    assert.equal(disReward.toNumber(), 0, "Distributor initial reward should be 0");
    assert.equal(retReward.toNumber(), 0, "Retailer initial reward should be 0");
  });

  // ========== Test 02: History Initialization ==========
  // Purpose: Verify that history array is empty upon deployment
  // Expected: History should contain 0 entries

  it("Test 02: History Initialization", async () => {
    const history = await sc.getHistory();
    assert.equal(history.length, 0, "Initial history should be empty");
  });

  // ========== Test 03: Constructor Independent AddressValidation ==========
  // Purpose: Verify that constructor rejects duplicate addresses
  // Expected: Should revert with specific error message

  it("Test 03: Constructor Independent AddressValidation", async () => {
    try {
      await SupplyChainWithIncentives.new(manufacturer, manufacturer, retailer);
      assert.fail("Should have rejected duplicate addresses");
    } catch (error) {
      assert.include(error.message, "Please use 3 different addresses for all roles");
    }
  });

  // ========== Test 04: Access Control for Unauthorized Users ==========
  // Purpose: Verify that unauthorized users cannot update status
  // Expected: Transaction should revert with authorization error

  it("Test 04: Access Control for Unauthorized Users", async () => {
    try {
      await sc.newStatus("Unauthorized", { from: outsider });
      assert.fail("Should reject unauthorized user");
    } catch (error) {
      assert.include(error.message, "Not authorized");
    }
  });

  // ========== Test 05a,b,c: Status Updates and Rewards Function Checking for Authorized Users ==========
  // Purpose: Verify manufacturer can update status and receive rewards
  // Expected: Manufacturer receives 10 rewards, history has 1 entry

  it("Test 05a: Manufacturer Status Update and Rewards", async () => {
    await sc.newStatus("Product manufactured", { from: manufacturer });
    
    const reward = await sc.getRewardBalance(manufacturer);
    assert.equal(reward.toNumber(), 10, "Manufacturer should get 10 rewards");
    
    const history = await sc.getHistory();
    assert.equal(history.length, 1, "History should have 1 entry");
  });

  it("Test 05b: Distributor Status Update and Rewards", async () => {
    await sc.newStatus("Product shipped", { from: distributor });
    
    const reward = await sc.getRewardBalance(distributor);
    assert.equal(reward.toNumber(), 10, "Distributor should get 10 rewards");
  });

  it("Test 05c: Retailer Status Update and Rewards", async () => {
    await sc.newStatus("Product manufactured", { from: manufacturer });
    await sc.newStatus("Product shipped", { from: distributor });
    await sc.newStatus("Product sold", { from: retailer });
    
    const reward = await sc.getRewardBalance(retailer);
    assert.equal(reward.toNumber(), 10, "Retailer should get 10 rewards");
    
    const history = await sc.getHistory();
    assert.equal(history.length, 3, "History should have 3 entries");
  });

  // ========== Test 06: History Tracking ==========
  // Purpose: Verify multiple roles can update and history accumulates correctly
  // Expected: All three roles update successfully, history contains 3 entries

  it("Test 06: History Tracking", async () => {
    // Simulate supply chain workflow: manufacturer → distributor → retailer
    await sc.newStatus("Product manufactured", { from: manufacturer });
    await sc.newStatus("Product shipped", { from: distributor });
    await sc.newStatus("Product sold", { from: retailer });
    
    // Verify retailer received rewards for their update
    const reward = await sc.getRewardBalance(retailer);
    assert.equal(reward.toNumber(), 10, "Retailer should get 10 rewards");
    
    // Verify history contains all three updates
    const history = await sc.getHistory();
    assert.equal(history.length, 3, "History should have 3 entries");
  });

  // ========== Test 07: Reward Accumulation ==========
  // Purpose: Verify that rewards accumulate for multiple updates by same role
  // Expected: Manufacturer receives 20 rewards after 2 updates
  it("Test 07: Reward Accumulation", async () => {
    // Manufacturer performs two status updates
    await sc.newStatus("First update", { from: manufacturer });
    await sc.newStatus("Second update", { from: manufacturer });
    
    // Verify rewards accumulated to 20 (10 + 10)
    const reward = await sc.getRewardBalance(manufacturer);
    assert.equal(reward.toNumber(), 20, "Should have 20 rewards after 2 updates");
  });
});