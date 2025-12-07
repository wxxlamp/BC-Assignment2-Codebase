const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow", function () {
  let multiSigEscrow;
  let buyer, seller, mediator, other;
  const DEPOSIT_AMOUNT = ethers.parseEther("1.0");
  const ZERO_ADDRESS = ethers.ZeroAddress;

  beforeEach(async function () {
    [buyer, seller, mediator, other] = await ethers.getSigners();

    const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    multiSigEscrow = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
    await multiSigEscrow.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should set the correct participants", async function () {
      expect(await multiSigEscrow.buyer()).to.equal(buyer.address);
      expect(await multiSigEscrow.seller()).to.equal(seller.address);
      expect(await multiSigEscrow.mediator()).to.equal(mediator.address);
    });

    it("Should reject deployment with zero addresses", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");

      await expect(
        MultiSigEscrow.deploy(ZERO_ADDRESS, seller.address, mediator.address)
      ).to.be.revertedWith("Invalid buyer address");
    });

    it("Should reject deployment with duplicate participants", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");

      await expect(
        MultiSigEscrow.deploy(buyer.address, buyer.address, mediator.address)
      ).to.be.revertedWith("Participants must be unique");
    });
  });

  describe("Deposit", function () {
    it("Should allow buyer to deposit funds", async function () {
      await expect(
        multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT })
      ).to.emit(multiSigEscrow, "EscrowDeposited");

      expect(await multiSigEscrow.escrowAmount()).to.equal(DEPOSIT_AMOUNT);
    });

    it("Should reject deposit by non-buyer", async function () {
      await expect(
        multiSigEscrow.connect(seller).deposit({ value: DEPOSIT_AMOUNT })
      ).to.be.revertedWith("Only buyer can call this");
    });

    it("Should reject zero deposit", async function () {
      await expect(
        multiSigEscrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("Deposit amount must be greater than zero");
    });
  });

  describe("Approval", function () {
    beforeEach(async function () {
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    });

    it("Should allow all participants to approve release", async function () {
      await expect(multiSigEscrow.connect(buyer).approveRelease())
        .to.emit(multiSigEscrow, "ApprovalGranted");

      expect(await multiSigEscrow.approvalCount()).to.equal(1);
      expect(await multiSigEscrow.hasParticipantApproved(buyer.address)).to.equal(true);
    });

    it("Should reject approval by non-participants", async function () {
      await expect(
        multiSigEscrow.connect(other).approveRelease()
      ).to.be.revertedWith("Not a participant");
    });

    it("Should prevent double approval", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();

      await expect(
        multiSigEscrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Already approved");
    });
  });

  describe("Finalization", function () {
    beforeEach(async function () {
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    });

    it("Should release funds with 2 approvals", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();

      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      await expect(multiSigEscrow.finalizeRelease())
        .to.emit(multiSigEscrow, "FundsReleased");

      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(DEPOSIT_AMOUNT);

      expect(await multiSigEscrow.fundsReleased()).to.equal(true);
    });

    it("Should reject finalization without minimum approvals", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();

      await expect(
        multiSigEscrow.finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals (need at least 2)");
    });

    it("Should reject finalization after funds released", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();
      await multiSigEscrow.finalizeRelease();

      await expect(
        multiSigEscrow.finalizeRelease()
      ).to.be.revertedWith("Funds already released");
    });
  });

  describe("Status", function () {
    it("Should return correct escrow status", async function () {
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");

      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();

      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Approved");

      await multiSigEscrow.finalizeRelease();
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
    });
  });
});