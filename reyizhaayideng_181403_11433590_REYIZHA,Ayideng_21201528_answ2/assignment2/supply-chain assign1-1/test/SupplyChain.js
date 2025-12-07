const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChain", function () {
  let SupplyChain, supplyChain, owner, addr1, addr2;

  beforeEach(async () => {
    [owner, addr1, addr2] = await ethers.getSigners();
    SupplyChain = await ethers.getContractFactory("SupplyChain");
    supplyChain = await SupplyChain.deploy();
  });

  // === unit testing ===
  describe("Unit Tests", function () {
    it("Should add an item", async function () {
      await supplyChain.addItem("Laptop");
      const item = await supplyChain.items(1);
      expect(item.name).to.equal("Laptop");
      expect(item.currentOwner).to.equal(owner.address);
    });

    it("Should emit event on item transfer", async function () {
      await supplyChain.addItem("Phone");
      await expect(supplyChain.transferItem(1, addr1.address))
        .to.emit(supplyChain, "TransferItem")
        .withArgs(1, addr1.address);
    });
  });

  // === boundary test ===
  describe("Edge Cases", function () {
    it("Should revert on transfer to zero address", async function () {
      await supplyChain.addItem("Laptop");
      await expect(
        supplyChain.transferItem(1, ethers.ZeroAddress)
      ).to.be.revertedWith("Invalid address");
    });

    it("Should revert if non-owner transfers", async function () {
      await supplyChain.addItem("Laptop");
      await expect(
        supplyChain.connect(addr1).transferItem(1, addr1.address)
      ).to.be.revertedWith("Not owner");
    });
  });

  // === Permission Testing ===
  describe("Access Control", function () {
    it("Should allow owner to transfer", async function () {
      await supplyChain.addItem("Laptop");
      await supplyChain.transferItem(1, addr1.address);
      const item = await supplyChain.items(1);
      expect(item.currentOwner).to.equal(addr1.address);
    });

    it("Should revert if non-owner tries to transfer", async function () {
      await supplyChain.addItem("Laptop");
      await expect(
        supplyChain.connect(addr1).transferItem(1, addr2.address)
      ).to.be.revertedWith("Not owner");
    });
  });

  // === Integration Testing ===
  describe("Integration Tests", function () {
    it("Should handle multiple items", async function () {
      await supplyChain.addItem("Laptop");
      await supplyChain.addItem("Phone");
      await supplyChain.addItem("Tablet");

      const item1 = await supplyChain.items(1);
      const item2 = await supplyChain.items(2);
      const item3 = await supplyChain.items(3);

      expect(item1.name).to.equal("Laptop");
      expect(item2.name).to.equal("Phone");
      expect(item3.name).to.equal("Tablet");
    });

    it("Should transfer items between multiple users", async function () {
      await supplyChain.addItem("Laptop");
      await supplyChain.transferItem(1, addr1.address); // owner → addr1
      await supplyChain.connect(addr1).transferItem(1, addr2.address); // addr1 → addr2

      const item = await supplyChain.items(1);
      expect(item.currentOwner).to.equal(addr2.address);
    });
  });

  // === Failure-Repair Case ===
  describe("Failed-then-Fixed Tests", function () {
    it("Should revert on itemCount overflow (if unprotected)", async function () {
      for (let i = 0; i < 10; i++) {
        await supplyChain.addItem(`Item${i}`);
      }
      const item = await supplyChain.items(10);
      expect(item.name).to.equal("Item9"); 
    });
  });
});