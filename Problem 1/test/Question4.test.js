const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow", function () {
  let MultiSigEscrow;
  let escrow;
  let buyer, seller, mediator, unauthorized;

  beforeEach(async function () {
    [buyer, seller, mediator, unauthorized] = await ethers.getSigners();
    MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    escrow = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
  });

  // Unit Tests
  describe("Deployment", function () {
    it("Should set roles correctly", async function () {
      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
    });

    it("Should revert if roles are invalid or duplicate", async function () {
      await expect(MultiSigEscrow.deploy(ethers.ZeroAddress, seller.address, mediator.address))
        .to.be.revertedWith("Invalid buyer address");
      await expect(MultiSigEscrow.deploy(buyer.address, buyer.address, mediator.address))
        .to.be.revertedWith("Roles must be unique");
    });
  });

  describe("deposit", function () {
    it("Should allow buyer to deposit", async function () {
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      expect(await escrow.escrowAmount()).to.equal(ethers.parseEther("1"));
    });

    it("Should revert if not buyer", async function () {
      await expect(escrow.connect(seller).deposit({ value: ethers.parseEther("1") }))
        .to.be.revertedWith("Only buyer can deposit");
    });

    it("Should revert if deposit already made", async function () {
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await expect(escrow.connect(buyer).deposit({ value: ethers.parseEther("1") }))
        .to.be.revertedWith("Deposit already made");
    });
  });

  describe("approveRelease", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
    });

    it("Should allow role to approve", async function () {
      await escrow.connect(buyer).approveRelease();
      await expect(escrow.connect(buyer).approveRelease())
        .to.be.revertedWith("Already approved");  // Indirect check
    });

    it("Should revert if unauthorized", async function () {
      await expect(escrow.connect(unauthorized).approveRelease())
        .to.be.revertedWith("Unauthorized");
    });
  });

  describe("finalizeRelease", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
    });

    it("Should revert if <2 approvals", async function () {
      await escrow.connect(buyer).approveRelease();
      await expect(escrow.finalizeRelease())
        .to.be.revertedWith("Need at least 2 approvals");
    });
  });

  // Integration Tests
    describe("Full escrow flow", function () {
    it("Should deposit, approve (2x), finalize, and release funds", async function () {
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();

      const initialBalance = await ethers.provider.getBalance(seller.address);
      await escrow.finalizeRelease();
      const newBalance = await ethers.provider.getBalance(seller.address);
      expect(newBalance - initialBalance).to.equal(ethers.parseEther("1"));

      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should emit events on approvals and release", async function () {
      await escrow.connect(buyer).deposit({ value: 100 });
      await expect(escrow.connect(buyer).approveRelease())
        .to.emit(escrow, "ApprovalLogged")
        .withArgs(buyer.address);
    });
  });
});