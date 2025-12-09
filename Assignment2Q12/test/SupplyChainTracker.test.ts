// SPDX-License-Identifier: MIT
import { expect } from "chai";
import { ethers } from "hardhat";

describe("SupplyChainTracker - Comprehensive Tests", function () {
  let supplyChainFactory: any;
  let supplyChain: any;
  let manufacturer: any;
  let distributor: any;
  let retailer: any;
  let attacker: any;

  beforeEach(async function () {
    const signers = await ethers.getSigners();
    const deployer = signers[0];
    manufacturer = signers[1];
    distributor = signers[2];
    retailer = signers[3];
    attacker = signers[4];
    supplyChainFactory = await ethers.getContractFactory("SupplyChainTracker");
    supplyChain = await supplyChainFactory.deploy(manufacturer.address, distributor.address, retailer.address);
  });

  describe("Deployment", function () {
    it("should set correct roles", async function () {
      expect(await supplyChain.manufacturer()).to.equal(manufacturer.address);
      expect(await supplyChain.distributor()).to.equal(distributor.address);
      expect(await supplyChain.retailer()).to.equal(retailer.address);
    });

    it("should reject zero address for manufacturer", async function () {
      await expect(
        supplyChainFactory.deploy(ethers.constants.AddressZero, distributor.address, retailer.address)
      ).to.be.revertedWith("Invalid manufacturer address");
    });

    it("should reject zero address for distributor", async function () {
      await expect(
        supplyChainFactory.deploy(manufacturer.address, ethers.constants.AddressZero, retailer.address)
      ).to.be.revertedWith("Invalid distributor address");
    });

    it("should reject zero address for retailer", async function () {
      await expect(
        supplyChainFactory.deploy(manufacturer.address, distributor.address, ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid retailer address");
    });

    it("should deploy RewardToken contract", async function () {
      const tokenAddress = await supplyChain.rewardToken();
      expect(tokenAddress).to.not.equal(ethers.constants.AddressZero);
    });
  });

  describe("updateStatus", function () {
    it("should deny updates from unauthorized users", async function () {
      await expect(supplyChain.connect(attacker).updateStatus("Shipped")).to.be.revertedWith("Not authorized");
    });

    it("should reject empty status", async function () {
      await expect(supplyChain.connect(manufacturer).updateStatus("")).to.be.revertedWith("Status cannot be empty");
    });

    it("should allow manufacturer to update status", async function () {
      await expect(supplyChain.connect(manufacturer).updateStatus("Packed"))
        .to.emit(supplyChain, "StatusUpdated")
        .withArgs("Packed", manufacturer.address);
      const history = await supplyChain.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal("Packed");
    });

    it("should allow distributor to update status", async function () {
      await supplyChain.connect(distributor).updateStatus("In Transit");
      const history = await supplyChain.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal("In Transit");
    });

    it("should allow retailer to update status", async function () {
      await supplyChain.connect(retailer).updateStatus("Delivered");
      const history = await supplyChain.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal("Delivered");
    });

    it("should handle multiple status updates", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Packed");
      await supplyChain.connect(distributor).updateStatus("Shipped");
      await supplyChain.connect(retailer).updateStatus("Delivered");
      const history = await supplyChain.getHistory();
      expect(history.length).to.equal(3);
      expect(history[0]).to.equal("Packed");
      expect(history[1]).to.equal("Shipped");
      expect(history[2]).to.equal("Delivered");
    });
  });

  describe("Reward System", function () {
    it("should mint rewards for each update", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Packed");
      const balance = await supplyChain.getRewardBalance(manufacturer.address);
      expect(balance).to.equal(ethers.utils.parseEther("1.0"));
    });

    it("should accumulate rewards for multiple updates", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Packed");
      await supplyChain.connect(manufacturer).updateStatus("Quality Checked");
      const balance = await supplyChain.getRewardBalance(manufacturer.address);
      expect(balance).to.equal(ethers.utils.parseEther("2.0"));
    });

    it("should track rewards separately for each participant", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Packed");
      await supplyChain.connect(distributor).updateStatus("Shipped");
      await supplyChain.connect(retailer).updateStatus("Delivered");
      expect(await supplyChain.getRewardBalance(manufacturer.address)).to.equal(ethers.utils.parseEther("1.0"));
      expect(await supplyChain.getRewardBalance(distributor.address)).to.equal(ethers.utils.parseEther("1.0"));
      expect(await supplyChain.getRewardBalance(retailer.address)).to.equal(ethers.utils.parseEther("1.0"));
    });

    it("should reject zero address when querying balance", async function () {
      await expect(supplyChain.getRewardBalance(ethers.constants.AddressZero))
        .to.be.revertedWith("Invalid participant address");
    });
  });

  describe("getHistory", function () {
    it("should return empty array initially", async function () {
      const history = await supplyChain.getHistory();
      expect(history.length).to.equal(0);
    });

    it("should return complete history", async function () {
      await supplyChain.connect(manufacturer).updateStatus("Status1");
      await supplyChain.connect(distributor).updateStatus("Status2");
      await supplyChain.connect(retailer).updateStatus("Status3");
      const history = await supplyChain.getHistory();
      expect(history).to.deep.equal(["Status1", "Status2", "Status3"]);
    });
  });
});


