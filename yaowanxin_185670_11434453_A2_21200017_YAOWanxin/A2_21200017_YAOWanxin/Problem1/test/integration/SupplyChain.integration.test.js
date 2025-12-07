const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker - Integration Tests", function () {
  let supplyChainTracker;
  let owner, manufacturer, distributor, retailer;

  beforeEach(async function () {
    // Get signers
    [owner, manufacturer, distributor, retailer] = await ethers.getSigners();

    // Deploy contract
    const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    supplyChainTracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
  });

  describe("End-to-End Product Journey", function () {
    it("should track complete product journey from manufacturer to retailer", async function () {
      const REWARD_PER_UPDATE = await supplyChainTracker.REWARD_PER_UPDATE();

      // Verify initial state
      let history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal("Contract deployed - Supply chain initialized");

      // Step 1: Manufacturer creates and processes the product
      await supplyChainTracker.connect(manufacturer).updateStatus("Raw materials received");
      await supplyChainTracker.connect(manufacturer).updateStatus("Product manufactured");
      await supplyChainTracker.connect(manufacturer).updateStatus("Quality check passed");
      await supplyChainTracker.connect(manufacturer).updateStatus("Ready for shipment");

      // Verify manufacturer's updates
      history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(5); // 1 initial + 4 manufacturer updates
      expect(history[1]).to.equal("[MANUFACTURER] Raw materials received");
      expect(history[2]).to.equal("[MANUFACTURER] Product manufactured");
      expect(history[3]).to.equal("[MANUFACTURER] Quality check passed");
      expect(history[4]).to.equal("[MANUFACTURER] Ready for shipment");

      // Verify manufacturer's reward balance
      let manufacturerBalance = await supplyChainTracker.getRewardBalance(manufacturer.address);
      expect(manufacturerBalance).to.equal(REWARD_PER_UPDATE * 4n);

      // Step 2: Distributor receives and handles the product
      await supplyChainTracker.connect(distributor).updateStatus("Product received at warehouse");
      await supplyChainTracker.connect(distributor).updateStatus("Inventory logged");
      await supplyChainTracker.connect(distributor).updateStatus("Dispatched to retailer");

      // Verify distributor's updates
      history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(8); // 5 previous + 3 distributor updates
      expect(history[5]).to.equal("[DISTRIBUTOR] Product received at warehouse");
      expect(history[6]).to.equal("[DISTRIBUTOR] Inventory logged");
      expect(history[7]).to.equal("[DISTRIBUTOR] Dispatched to retailer");

      // Verify distributor's reward balance
      let distributorBalance = await supplyChainTracker.getRewardBalance(distributor.address);
      expect(distributorBalance).to.equal(REWARD_PER_UPDATE * 3n);

      // Step 3: Retailer receives and sells the product
      await supplyChainTracker.connect(retailer).updateStatus("Product received at store");
      await supplyChainTracker.connect(retailer).updateStatus("Added to inventory");
      await supplyChainTracker.connect(retailer).updateStatus("Product sold to customer");

      // Verify retailer's updates
      history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(11); // 8 previous + 3 retailer updates
      expect(history[8]).to.equal("[RETAILER] Product received at store");
      expect(history[9]).to.equal("[RETAILER] Added to inventory");
      expect(history[10]).to.equal("[RETAILER] Product sold to customer");

      // Verify retailer's reward balance
      let retailerBalance = await supplyChainTracker.getRewardBalance(retailer.address);
      expect(retailerBalance).to.equal(REWARD_PER_UPDATE * 3n);

      // Final verification: Check complete history integrity
      const finalHistory = await supplyChainTracker.getHistory();
      expect(finalHistory.length).to.equal(11);
      
      // Verify history contains all expected entries in correct order
      expect(finalHistory[0]).to.include("Contract deployed");
      expect(finalHistory[1]).to.include("MANUFACTURER");
      expect(finalHistory[2]).to.include("MANUFACTURER");
      expect(finalHistory[3]).to.include("MANUFACTURER");
      expect(finalHistory[4]).to.include("MANUFACTURER");
      expect(finalHistory[5]).to.include("DISTRIBUTOR");
      expect(finalHistory[6]).to.include("DISTRIBUTOR");
      expect(finalHistory[7]).to.include("DISTRIBUTOR");
      expect(finalHistory[8]).to.include("RETAILER");
      expect(finalHistory[9]).to.include("RETAILER");
      expect(finalHistory[10]).to.include("RETAILER");

      // Verify total rewards distributed
      const totalRewards = manufacturerBalance + distributorBalance + retailerBalance;
      expect(totalRewards).to.equal(REWARD_PER_UPDATE * 10n); // 4 + 3 + 3 updates
    });

    it("should handle multiple status updates by different roles with correct reward accumulation", async function () {
      const REWARD_PER_UPDATE = await supplyChainTracker.REWARD_PER_UPDATE();

      // Simulate a complex workflow with interleaved updates
      await supplyChainTracker.connect(manufacturer).updateStatus("Batch 1 started");
      await supplyChainTracker.connect(manufacturer).updateStatus("Batch 1 completed");
      
      await supplyChainTracker.connect(distributor).updateStatus("Batch 1 received");
      
      await supplyChainTracker.connect(manufacturer).updateStatus("Batch 2 started");
      
      await supplyChainTracker.connect(retailer).updateStatus("Batch 1 arrived at store");
      
      await supplyChainTracker.connect(manufacturer).updateStatus("Batch 2 completed");
      await supplyChainTracker.connect(distributor).updateStatus("Batch 2 received");
      await supplyChainTracker.connect(retailer).updateStatus("Batch 2 arrived at store");

      // Verify history has correct number of entries
      const history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(9); // 1 initial + 8 updates

      // Verify reward balances
      const manufacturerBalance = await supplyChainTracker.getRewardBalance(manufacturer.address);
      const distributorBalance = await supplyChainTracker.getRewardBalance(distributor.address);
      const retailerBalance = await supplyChainTracker.getRewardBalance(retailer.address);

      expect(manufacturerBalance).to.equal(REWARD_PER_UPDATE * 4n); // 4 updates
      expect(distributorBalance).to.equal(REWARD_PER_UPDATE * 2n);  // 2 updates
      expect(retailerBalance).to.equal(REWARD_PER_UPDATE * 2n);     // 2 updates

      // Verify history integrity - each entry should have correct role prefix
      expect(history[1]).to.include("[MANUFACTURER]");
      expect(history[2]).to.include("[MANUFACTURER]");
      expect(history[3]).to.include("[DISTRIBUTOR]");
      expect(history[4]).to.include("[MANUFACTURER]");
      expect(history[5]).to.include("[RETAILER]");
      expect(history[6]).to.include("[MANUFACTURER]");
      expect(history[7]).to.include("[DISTRIBUTOR]");
      expect(history[8]).to.include("[RETAILER]");
    });

    it("should maintain history integrity with multiple entries from same role", async function () {
      const REWARD_PER_UPDATE = await supplyChainTracker.REWARD_PER_UPDATE();

      // Manufacturer makes multiple consecutive updates
      const manufacturerUpdates = [
        "Materials sourced",
        "Production line setup",
        "Manufacturing in progress",
        "Quality inspection",
        "Packaging completed",
        "Ready for pickup"
      ];

      for (const update of manufacturerUpdates) {
        await supplyChainTracker.connect(manufacturer).updateStatus(update);
      }

      // Verify all updates are recorded
      const history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(1 + manufacturerUpdates.length);

      // Verify each update is present with correct prefix
      for (let i = 0; i < manufacturerUpdates.length; i++) {
        expect(history[i + 1]).to.equal(`[MANUFACTURER] ${manufacturerUpdates[i]}`);
      }

      // Verify reward accumulation
      const balance = await supplyChainTracker.getRewardBalance(manufacturer.address);
      expect(balance).to.equal(REWARD_PER_UPDATE * BigInt(manufacturerUpdates.length));
    });

    it("should verify final state matches expected outcome after complete journey", async function () {
      const REWARD_PER_UPDATE = await supplyChainTracker.REWARD_PER_UPDATE();

      // Define expected journey
      const journey = [
        { role: manufacturer, status: "Product created" },
        { role: manufacturer, status: "Quality approved" },
        { role: distributor, status: "Received at warehouse" },
        { role: distributor, status: "In transit to retailer" },
        { role: retailer, status: "Received at store" },
        { role: retailer, status: "Available for sale" }
      ];

      // Execute journey
      for (const step of journey) {
        await supplyChainTracker.connect(step.role).updateStatus(step.status);
      }

      // Verify final state
      const finalHistory = await supplyChainTracker.getHistory();
      expect(finalHistory.length).to.equal(7); // 1 initial + 6 journey steps

      // Verify each participant's final reward balance
      const manufacturerBalance = await supplyChainTracker.getRewardBalance(manufacturer.address);
      const distributorBalance = await supplyChainTracker.getRewardBalance(distributor.address);
      const retailerBalance = await supplyChainTracker.getRewardBalance(retailer.address);

      expect(manufacturerBalance).to.equal(REWARD_PER_UPDATE * 2n);
      expect(distributorBalance).to.equal(REWARD_PER_UPDATE * 2n);
      expect(retailerBalance).to.equal(REWARD_PER_UPDATE * 2n);

      // Verify participants are correctly set
      const participants = await supplyChainTracker.getParticipants();
      expect(participants[0]).to.equal(manufacturer.address);
      expect(participants[1]).to.equal(distributor.address);
      expect(participants[2]).to.equal(retailer.address);

      // Verify history order and content
      expect(finalHistory[1]).to.include("Product created");
      expect(finalHistory[2]).to.include("Quality approved");
      expect(finalHistory[3]).to.include("Received at warehouse");
      expect(finalHistory[4]).to.include("In transit to retailer");
      expect(finalHistory[5]).to.include("Received at store");
      expect(finalHistory[6]).to.include("Available for sale");
    });
  });
});
