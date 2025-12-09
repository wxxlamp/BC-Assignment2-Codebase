const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let SupplyChainTracker;
  let supplyChain;
  let owner, manufacturer, distributor, retailer, unauthorized;

  beforeEach(async function () {
    [owner, manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();
    
    SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    supplyChain = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address, 
      retailer.address
    );
  });

  describe("Deployment", function () {
    it("Should set the right roles", async function () {
      expect(await supplyChain.manufacturer()).to.equal(manufacturer.address);
      expect(await supplyChain.distributor()).to.equal(distributor.address);
      expect(await supplyChain.retailer()).to.equal(retailer.address);
    });

    it("Should authorize the correct roles", async function () {
      expect(await supplyChain.checkAuthorization(manufacturer.address)).to.be.true;
      expect(await supplyChain.checkAuthorization(distributor.address)).to.be.true;
      expect(await supplyChain.checkAuthorization(retailer.address)).to.be.true;
      expect(await supplyChain.checkAuthorization(unauthorized.address)).to.be.false;
    });

    it("Should have initial token allocation", async function () {
      const manufacturerBalance = await supplyChain.getRewardBalance(manufacturer.address);
      const distributorBalance = await supplyChain.getRewardBalance(distributor.address);
      const retailerBalance = await supplyChain.getRewardBalance(retailer.address);
      
      expect(manufacturerBalance).to.equal(ethers.utils.parseEther("100"));
      expect(distributorBalance).to.equal(ethers.utils.parseEther("100"));
      expect(retailerBalance).to.equal(ethers.utils.parseEther("100"));
    });
  });

  describe("Status Updates", function () {
    it("Should allow authorized roles to update status", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Product Manufactured");
      
      const history = await supplyChain.getHistory();
      expect(history[1]).to.equal("Product Manufactured");
    });

    it("Should prevent unauthorized users from updating status", async function () {
      await expect(
        supplyChain.connect(unauthorized).updateStatus("Unauthorized Update")
      ).to.be.revertedWith("SupplyChain: Caller is not authorized");
    });

    it("Should emit StatusUpdated event", async function () {
      const tx = await supplyChain.connect(distributor).updateStatus("Shipped to Retailer");
      const receipt = await tx.wait();
      
      const event = receipt.events?.find(e => e.event === 'StatusUpdated');
      expect(event).to.not.be.undefined;
      
      expect(event.args.updater).to.equal(distributor.address);
      expect(event.args.status).to.equal("Shipped to Retailer");
      expect(event.args.timestamp).to.be.not.null;
      expect(event.args.historyIndex).to.be.not.null;
      
      expect(event.args.historyIndex.toNumber()).to.equal(1);
    });

    it("Should reject empty status", async function () {
      await expect(
        supplyChain.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("SupplyChain: Status cannot be empty");
    });
  });

  describe("Reward Mechanism", function () {
    it("Should reward users for status updates", async function () {
      const initialBalance = await supplyChain.getRewardBalance(manufacturer.address);
      
      await supplyChain.connect(manufacturer).updateStatus("Quality Check Passed");
      
      const finalBalance = await supplyChain.getRewardBalance(manufacturer.address);
      expect(finalBalance.sub(initialBalance)).to.equal(ethers.utils.parseEther("1"));
    });

    it("Should emit RewardGranted event", async function () {
      await expect(supplyChain.connect(retailer).updateStatus("Delivered to Customer"))
        .to.emit(supplyChain, "RewardGranted")
        .withArgs(retailer.address, ethers.utils.parseEther("1"));
    });
  });

  describe("History Tracking", function () {
    it("Should return complete history", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Packaged");
      await supplyChain.connect(distributor).updateStatus("Dispatched");
      await supplyChain.connect(retailer).updateStatus("Delivered");

      const history = await supplyChain.getHistory();
      expect(history).to.have.lengthOf(4); // 3 updates + 1 initial
      expect(history[0]).to.equal("Contract Deployed - Supply Chain Initialized");
      expect(history[1]).to.equal("Packaged");
      expect(history[2]).to.equal("Dispatched");
      expect(history[3]).to.equal("Delivered");
    });

    it("Should get status at specific index", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Test Status");
      const status = await supplyChain.getStatusAtIndex(1);
      expect(status).to.equal("Test Status");
    });

    it("Should reject invalid index", async function () {
      await expect(supplyChain.getStatusAtIndex(10))
        .to.be.revertedWith("SupplyChain: Index out of bounds");
    });

    it("Should get history length", async function () {
      expect(await supplyChain.getHistoryLength()).to.equal(1); // Initial status
      
      await supplyChain.connect(manufacturer).updateStatus("New Status");
      expect(await supplyChain.getHistoryLength()).to.equal(2);
    });
  });

  describe("Token Functionality", function () {
    it("Should have correct token name and symbol", async function () {
      expect(await supplyChain.name()).to.equal("SupplyChainToken");
      expect(await supplyChain.symbol()).to.equal("SCT");
    });
  });
});