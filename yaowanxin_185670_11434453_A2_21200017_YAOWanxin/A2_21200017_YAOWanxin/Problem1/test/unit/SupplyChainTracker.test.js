const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let supplyChainTracker;
  let owner, manufacturer, distributor, retailer, unauthorized;

  beforeEach(async function () {
    // Get signers
    [owner, manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();

    // Deploy contract
    const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    supplyChainTracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
  });

  describe("Constructor", function () {
    it("should initialize with valid addresses", async function () {
      expect(await supplyChainTracker.manufacturer()).to.equal(manufacturer.address);
      expect(await supplyChainTracker.distributor()).to.equal(distributor.address);
      expect(await supplyChainTracker.retailer()).to.equal(retailer.address);

      // Check initial status history
      const history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal("Contract deployed - Supply chain initialized");
    });

    it("should reject zero address for manufacturer", async function () {
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      await expect(
        SupplyChainTracker.deploy(
          ethers.ZeroAddress,
          distributor.address,
          retailer.address
        )
      ).to.be.revertedWith("Invalid manufacturer address");
    });

    it("should reject zero address for distributor", async function () {
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      await expect(
        SupplyChainTracker.deploy(
          manufacturer.address,
          ethers.ZeroAddress,
          retailer.address
        )
      ).to.be.revertedWith("Invalid distributor address");
    });

    it("should reject zero address for retailer", async function () {
      const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
      await expect(
        SupplyChainTracker.deploy(
          manufacturer.address,
          distributor.address,
          ethers.ZeroAddress
        )
      ).to.be.revertedWith("Invalid retailer address");
    });
  });

  describe("updateStatus", function () {
    it("should allow manufacturer to update status", async function () {
      const status = "Product manufactured";
      await expect(
        supplyChainTracker.connect(manufacturer).updateStatus(status)
      ).to.not.be.reverted;

      const history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(2);
      expect(history[1]).to.equal("[MANUFACTURER] " + status);
    });

    it("should allow distributor to update status", async function () {
      const status = "Product shipped";
      await expect(
        supplyChainTracker.connect(distributor).updateStatus(status)
      ).to.not.be.reverted;

      const history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(2);
      expect(history[1]).to.equal("[DISTRIBUTOR] " + status);
    });

    it("should allow retailer to update status", async function () {
      const status = "Product received";
      await expect(
        supplyChainTracker.connect(retailer).updateStatus(status)
      ).to.not.be.reverted;

      const history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(2);
      expect(history[1]).to.equal("[RETAILER] " + status);
    });

    it("should reject unauthorized addresses", async function () {
      const status = "Unauthorized update";
      await expect(
        supplyChainTracker.connect(unauthorized).updateStatus(status)
      ).to.be.revertedWith("Only authorized roles can submit new status records!!");
    });

    it("should reject empty status strings", async function () {
      await expect(
        supplyChainTracker.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("Status cannot be empty");
    });

    it("should accumulate reward balance after status updates", async function () {
      const REWARD_PER_UPDATE = await supplyChainTracker.REWARD_PER_UPDATE();

      // Initial balance should be 0
      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(0);

      // Update status once
      await supplyChainTracker.connect(manufacturer).updateStatus("First update");
      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(REWARD_PER_UPDATE);

      // Update status again
      await supplyChainTracker.connect(manufacturer).updateStatus("Second update");
      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(REWARD_PER_UPDATE * 2n);

      // Update status third time
      await supplyChainTracker.connect(manufacturer).updateStatus("Third update");
      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(REWARD_PER_UPDATE * 3n);
    });

    it("should emit StatusUpdated event", async function () {
      const status = "Product manufactured";
      const REWARD_PER_UPDATE = await supplyChainTracker.REWARD_PER_UPDATE();

      await expect(
        supplyChainTracker.connect(manufacturer).updateStatus(status)
      )
        .to.emit(supplyChainTracker, "StatusUpdated")
        .withArgs(manufacturer.address, status, REWARD_PER_UPDATE);
    });
  });

  describe("getHistory", function () {
    it("should return complete status history", async function () {
      // Initial history
      let history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(1);

      // Add manufacturer status
      await supplyChainTracker.connect(manufacturer).updateStatus("Manufactured");
      history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(2);
      expect(history[1]).to.equal("[MANUFACTURER] Manufactured");

      // Add distributor status
      await supplyChainTracker.connect(distributor).updateStatus("Shipped");
      history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(3);
      expect(history[2]).to.equal("[DISTRIBUTOR] Shipped");

      // Add retailer status
      await supplyChainTracker.connect(retailer).updateStatus("Received");
      history = await supplyChainTracker.getHistory();
      expect(history.length).to.equal(4);
      expect(history[3]).to.equal("[RETAILER] Received");
    });
  });

  describe("getRewardBalance", function () {
    it("should return correct balances for each participant", async function () {
      const REWARD_PER_UPDATE = await supplyChainTracker.REWARD_PER_UPDATE();

      // Initial balances should be 0
      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(0);
      expect(await supplyChainTracker.getRewardBalance(distributor.address)).to.equal(0);
      expect(await supplyChainTracker.getRewardBalance(retailer.address)).to.equal(0);

      // Manufacturer updates twice
      await supplyChainTracker.connect(manufacturer).updateStatus("Update 1");
      await supplyChainTracker.connect(manufacturer).updateStatus("Update 2");
      expect(await supplyChainTracker.getRewardBalance(manufacturer.address)).to.equal(REWARD_PER_UPDATE * 2n);

      // Distributor updates once
      await supplyChainTracker.connect(distributor).updateStatus("Update 1");
      expect(await supplyChainTracker.getRewardBalance(distributor.address)).to.equal(REWARD_PER_UPDATE);

      // Retailer updates three times
      await supplyChainTracker.connect(retailer).updateStatus("Update 1");
      await supplyChainTracker.connect(retailer).updateStatus("Update 2");
      await supplyChainTracker.connect(retailer).updateStatus("Update 3");
      expect(await supplyChainTracker.getRewardBalance(retailer.address)).to.equal(REWARD_PER_UPDATE * 3n);

      // Unauthorized user should have 0 balance
      expect(await supplyChainTracker.getRewardBalance(unauthorized.address)).to.equal(0);
    });
  });
});
