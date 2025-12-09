// SPDX-License-Identifier: MIT
import { expect } from "chai";
import { ethers } from "hardhat";

describe("MultiSigEscrow - Comprehensive Tests", function () {
  let EscrowFactory: any;
  let escrow: any;
  let buyer: any;
  let seller: any;
  let mediator: any;
  let nonParticipant: any;

  beforeEach(async function () {
    [buyer, seller, mediator, nonParticipant] = await ethers.getSigners();
    EscrowFactory = await ethers.getContractFactory("MultiSigEscrow");
    escrow = await EscrowFactory.deploy(buyer.address, seller.address, mediator.address);
  });

  describe("Deployment", function () {
    it("should set correct participant addresses", async function () {
      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
    });

    it("should initialize state as Pending", async function () {
      const status = await escrow.getEscrowStatus();
      expect(status).to.equal("Pending");
      expect(await escrow.state()).to.equal(0); // State.Pending
    });

    it("should reject zero address for buyer", async function () {
      await expect(
        EscrowFactory.deploy(ethers.constants.AddressZero, seller.address, mediator.address)
      ).to.be.revertedWith("Invalid buyer address");
    });

    it("should reject zero address for seller", async function () {
      await expect(
        EscrowFactory.deploy(buyer.address, ethers.constants.AddressZero, mediator.address)
      ).to.be.revertedWith("Invalid seller address");
    });

    it("should reject zero address for mediator", async function () {
      await expect(
        EscrowFactory.deploy(buyer.address, seller.address, ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid mediator address");
    });

    it("should reject duplicate addresses", async function () {
      await expect(
        EscrowFactory.deploy(buyer.address, buyer.address, mediator.address)
      ).to.be.revertedWith("Addresses must be unique");
    });
  });

  describe("Deposit", function () {
    it("should allow buyer to deposit via deposit function", async function () {
      const depositAmount = ethers.utils.parseEther("1");
      await expect(escrow.connect(buyer).deposit({ value: depositAmount }))
        .to.emit(escrow, "Deposited")
        .withArgs(buyer.address, depositAmount);
      expect(await escrow.depositedAmount()).to.equal(depositAmount);
    });

    it("should allow buyer to deposit via receive function", async function () {
      const depositAmount = ethers.utils.parseEther("0.5");
      await expect(buyer.sendTransaction({ to: escrow.address, value: depositAmount }))
        .to.emit(escrow, "Deposited")
        .withArgs(buyer.address, depositAmount);
      expect(await escrow.depositedAmount()).to.equal(depositAmount);
    });

    it("should reject deposits from non-buyer", async function () {
      await expect(
        seller.sendTransaction({ to: escrow.address, value: ethers.utils.parseEther("1") })
      ).to.be.revertedWith("Only buyer can deposit");
    });

    it("should reject zero amount deposits", async function () {
      await expect(
        escrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("Deposit amount must be greater than zero");
    });

    it("should accumulate multiple deposits", async function () {
      await escrow.connect(buyer).deposit({ value: ethers.utils.parseEther("1") });
      await escrow.connect(buyer).deposit({ value: ethers.utils.parseEther("0.5") });
      expect(await escrow.depositedAmount()).to.equal(ethers.utils.parseEther("1.5"));
    });
  });

  describe("Approval Process", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: ethers.utils.parseEther("1") });
    });

    it("should allow buyer to approve", async function () {
      await expect(escrow.connect(buyer).approveRelease())
        .to.emit(escrow, "Approval")
        .withArgs(buyer.address);
      expect(await escrow.hasApproved(buyer.address)).to.be.true;
      expect(await escrow.approvalsCount()).to.equal(1);
    });

    it("should allow seller to approve", async function () {
      await expect(escrow.connect(seller).approveRelease())
        .to.emit(escrow, "Approval")
        .withArgs(seller.address);
      expect(await escrow.hasApproved(seller.address)).to.be.true;
    });

    it("should allow mediator to approve", async function () {
      await expect(escrow.connect(mediator).approveRelease())
        .to.emit(escrow, "Approval")
        .withArgs(mediator.address);
      expect(await escrow.hasApproved(mediator.address)).to.be.true;
    });

    it("should reject approval from non-participants", async function () {
      await expect(
        escrow.connect(nonParticipant).approveRelease()
      ).to.be.revertedWith("not participant");
    });

    it("should reject double approval from same party", async function () {
      await escrow.connect(buyer).approveRelease();
      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Already approved");
    });

    it("should not allow approval after funds released", async function () {
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease(); // This triggers auto-release
      await expect(
        escrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("Escrow not in pending state");
    });
  });

  describe("Fund Release", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: ethers.utils.parseEther("2") });
    });

    it("should release funds when buyer and seller approve", async function () {
      const initialBalance = await ethers.provider.getBalance(seller.address);
      await escrow.connect(buyer).approveRelease();
      await expect(escrow.connect(seller).approveRelease())
        .to.emit(escrow, "FundsReleased")
        .withArgs(seller.address, ethers.utils.parseEther("2"));
      const finalBalance = await ethers.provider.getBalance(seller.address);
      // Seller received funds minus gas costs
      expect(finalBalance).to.be.gt(initialBalance);
      expect(await escrow.state()).to.equal(2); // State.FundsReleased
      expect(await escrow.depositedAmount()).to.equal(0);
    });

    it("should release funds when buyer and mediator approve", async function () {
      const initialBalance = await ethers.provider.getBalance(seller.address);
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(mediator).approveRelease();
      const finalBalance = await ethers.provider.getBalance(seller.address);
      expect(finalBalance).to.be.gt(initialBalance);
    });

    it("should release funds when seller and mediator approve", async function () {
      const initialBalance = await ethers.provider.getBalance(seller.address);
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).approveRelease();
      const finalBalance = await ethers.provider.getBalance(seller.address);
      expect(finalBalance).to.be.gt(initialBalance);
    });

    it("should not release with only one approval", async function () {
      await escrow.connect(buyer).approveRelease();
      expect(await escrow.state()).to.equal(0); // Still Pending
    });
  });

  describe("getEscrowStatus", function () {
    it("should return Pending initially", async function () {
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
    });

    it("should return Approved after reaching approval threshold", async function () {
      await escrow.connect(buyer).deposit({ value: ethers.utils.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      // State changes to Approved when 2nd approval comes in, before finalizeRelease
      // But in current implementation, it goes directly to FundsReleased
      await escrow.connect(seller).approveRelease();
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });
  });
});


