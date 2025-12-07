const {
  loadFixture,
} = require("@nomicfoundation/hardhat-toolbox/network-helpers");
const { anyValue } = require("@nomicfoundation/hardhat-chai-matchers/withArgs");
const { expect } = require("chai");

describe("SupplyChainTracker - Q1", function () {
  async function deploySupplyChainFixture() {
    const [manufacturer, distributor, retailer, other] = await ethers.getSigners();

    const Factory = await ethers.getContractFactory("SupplyChainTracker");
    const contract = await Factory.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );

    return { contract, manufacturer, distributor, retailer, other };
  }

  // --------------------------------------------------------------------------
  // --------------------------------------------------------------------------
  describe("Deployment", function () {
    it("should set roles correctly in constructor", async function () {
      const { contract, manufacturer, distributor, retailer } =
        await loadFixture(deploySupplyChainFixture);

      expect(await contract.manufacturer()).to.equal(manufacturer.address);
      expect(await contract.distributor()).to.equal(distributor.address);
      expect(await contract.retailer()).to.equal(retailer.address);
    });

    it("should revert if any role is zero address", async function () {
      const [, distributor, retailer] = await ethers.getSigners();
      const Factory = await ethers.getContractFactory("SupplyChainTracker");

      await expect(
        Factory.deploy(ethers.ZeroAddress, distributor.address, retailer.address)
      ).to.be.revertedWith("Manufacturer is zero address");
    });

    it("should revert if roles are not distinct", async function () {
      const [manufacturer, distributor, retailer] = await ethers.getSigners();
      const Factory = await ethers.getContractFactory("SupplyChainTracker");

      // manufacturer == distributor
      await expect(
        Factory.deploy(manufacturer.address, manufacturer.address, retailer.address)
      ).to.be.revertedWith("Roles must be distinct");
    });
  });

  // --------------------------------------------------------------------------
  // --------------------------------------------------------------------------
  describe("updateStatus", function () {
    it("should reject unauthorised caller", async function () {
      const { contract, other } = await loadFixture(deploySupplyChainFixture);

      await expect(
        contract.connect(other).updateStatus("Manufactured")
      ).to.be.revertedWith("Not authorised");
    });

    it("should reject empty status strings", async function () {
      const { contract, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await expect(
        contract.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("Empty status not allowed");
    });

    it("should append history and reward authorised caller", async function () {
      const { contract, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await contract.connect(manufacturer).updateStatus("Manufactured");

      expect(await contract.getHistoryLength()).to.equal(1n);

      const history = await contract.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal("Manufactured");

      // REWARD_PER_UPDATE = 1
      const balance = await contract.getRewardBalance(manufacturer.address);
      expect(balance).to.equal(1n);
    });

    it("should track rewards per role independently and preserve order", async function () {
      const { contract, manufacturer, distributor, retailer } =
        await loadFixture(deploySupplyChainFixture);

      await contract.connect(manufacturer).updateStatus("Manufactured");
      await contract.connect(distributor).updateStatus("In transit");
      await contract.connect(retailer).updateStatus("Delivered");

      expect(await contract.getHistoryLength()).to.equal(3n);

      const history = await contract.getHistory();
      expect(history[0]).to.equal("Manufactured");
      expect(history[1]).to.equal("In transit");
      expect(history[2]).to.equal("Delivered");

      expect(await contract.getRewardBalance(manufacturer.address)).to.equal(1n);
      expect(await contract.getRewardBalance(distributor.address)).to.equal(1n);
      expect(await contract.getRewardBalance(retailer.address)).to.equal(1n);
    });

        //  reward farming
    it("should NOT reward multiple consecutive identical updates from the same role", async function () {
      const { contract, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await contract.connect(manufacturer).updateStatus("X");
      const balanceAfterFirst = await contract.getRewardBalance(manufacturer.address);
      expect(balanceAfterFirst).to.equal(1n);

      await contract.connect(manufacturer).updateStatus("X");

      const balanceAfterSecond = await contract.getRewardBalance(manufacturer.address);
      expect(
        balanceAfterSecond,
        "Reward should NOT increase on repeated identical updates (exposes farming flaw)"
      ).to.equal(1n);
    });


  });



  // --------------------------------------------------------------------------
  // --------------------------------------------------------------------------
  describe("Events", function () {
    it("should emit StatusUpdated event on valid update", async function () {
      const { contract, manufacturer } = await loadFixture(deploySupplyChainFixture);

      await expect(
        contract.connect(manufacturer).updateStatus("Packed")
      )
        .to.emit(contract, "StatusUpdated")
        .withArgs(
          manufacturer.address,
          "Packed",
          anyValue, // timestamp
          1n        // newRewardBalance = 1
        );
    });
  });

  // --------------------------------------------------------------------------
  // --------------------------------------------------------------------------
  describe("View helpers", function () {
    it("should return zero reward for address with no updates", async function () {
      const { contract, other } = await loadFixture(deploySupplyChainFixture);

      expect(await contract.getRewardBalance(other.address)).to.equal(0n);
    });

    it("should return empty history initially", async function () {
      const { contract } = await loadFixture(deploySupplyChainFixture);

      expect(await contract.getHistoryLength()).to.equal(0n);
      const history = await contract.getHistory();
      expect(history.length).to.equal(0);
    });
  });
});
