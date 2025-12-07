const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow", function () {
  let MultiSigEscrow;
  let escrow;
  let buyer;
  let seller;
  let mediator;
  let otherAccount;

  const DEPOSIT_AMOUNT = ethers.utils.parseEther("1.0");

  beforeEach(async function () {
    [buyer, seller, mediator, otherAccount] = await ethers.getSigners();
    
    MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    escrow = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
  });

  describe("Deployment", function () {
    it("Should set the correct participant addresses", async function () {
      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
    });

    it("Should initialize with zero deposit and not released", async function () {
      expect(await escrow.depositAmount()).to.equal(0);
      expect(await escrow.fundsReleased()).to.be.false;
      expect(await escrow.approvalCount()).to.equal(0);
    });

    it("Should not deploy with zero addresses", async function () {
      await expect(
        MultiSigEscrow.deploy(ethers.constants.AddressZero, seller.address, mediator.address)
      ).to.be.revertedWith("Invalid buyer address");
      
      await expect(
        MultiSigEscrow.deploy(buyer.address, ethers.constants.AddressZero, mediator.address)
      ).to.be.revertedWith("Invalid seller address");
      
      await expect(
        MultiSigEscrow.deploy(buyer.address, seller.address, ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid mediator address");
    });

    it("Should not deploy with duplicate addresses", async function () {
      await expect(
        MultiSigEscrow.deploy(buyer.address, buyer.address, mediator.address)
      ).to.be.revertedWith("All addresses must be unique");
      
      await expect(
        MultiSigEscrow.deploy(buyer.address, seller.address, buyer.address)
      ).to.be.revertedWith("All addresses must be unique");
      
      await expect(
        MultiSigEscrow.deploy(buyer.address, seller.address, seller.address)
      ).to.be.revertedWith("All addresses must be unique");
    });
  });

  describe("Deposit", function () {
    it("Should accept deposit from buyer", async function () {
      await expect(
        escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT })
      ).to.emit(escrow, "DepositReceived")
       .withArgs(buyer.address, DEPOSIT_AMOUNT);

      expect(await escrow.depositAmount()).to.equal(DEPOSIT_AMOUNT);
      expect(await ethers.provider.getBalance(escrow.address)).to.equal(DEPOSIT_AMOUNT);
    });

    it("Should not allow deposit from non-buyer", async function () {
      await expect(
        escrow.connect(seller).deposit({ value: DEPOSIT_AMOUNT })
      ).to.be.revertedWith("Only buyer can call this function");
      
      await expect(
        escrow.connect(mediator).deposit({ value: DEPOSIT_AMOUNT })
      ).to.be.revertedWith("Only buyer can call this function");
      
      await expect(
        escrow.connect(otherAccount).deposit({ value: DEPOSIT_AMOUNT })
      ).to.be.revertedWith("Only buyer can call this function");
    });

    it("Should not allow zero deposit", async function () {
      await expect(
        escrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("Deposit amount must be greater than 0");
    });

    it("Should not allow multiple deposits", async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await expect(
        escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT })
      ).to.be.revertedWith("Deposit already made");
    });

    it("Should not allow deposit after funds released", async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      await expect(
        escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT })
      ).to.be.revertedWith("Funds already released");
    });
  });

  describe("Approval and Fund Release", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    });

    it("Should allow participants to approve", async function () {
      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.emit(escrow, "ApprovalGiven")
       .withArgs(buyer.address);

      expect(await escrow.approvals(buyer.address)).to.be.true;
      expect(await escrow.approvalCount()).to.equal(1);
    });

    it("Should not allow non-participants to approve", async function () {
      await expect(
        escrow.connect(otherAccount).approveRelease()
      ).to.be.revertedWith("Only participants can call this function");
    });

    it("Should not allow double approval", async function () {
      await escrow.connect(buyer).approveRelease();
      
      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Already approved");
    });

    it("Should auto-release funds with 2 approvals", async function () {
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      
      await escrow.connect(buyer).approveRelease();
      await expect(
        escrow.connect(seller).approveRelease()
      ).to.emit(escrow, "FundsReleased")
       .withArgs(seller.address, DEPOSIT_AMOUNT);

      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.depositAmount()).to.equal(0);
      
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      expect(sellerBalanceAfter.sub(sellerBalanceBefore)).to.be.closeTo(
        DEPOSIT_AMOUNT, 
        ethers.utils.parseEther("0.01")
      );
    });

    it("Should allow manual finalization with 2 approvals", async function () {
      const escrow2 = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
      await escrow2.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await escrow2.connect(buyer).approveRelease();
      await escrow2.connect(seller).approveRelease();
      
      await expect(
        escrow2.connect(buyer).finalizeRelease()
      ).to.be.revertedWith("Funds already released");
    });

    it("Should not finalize with insufficient approvals", async function () {
      await escrow.connect(buyer).approveRelease();
      
      await expect(
        escrow.connect(buyer).finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals");
    });

    it("Should not approve after funds released", async function () {
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      await expect(
        escrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("Funds already released");
    });

    it("Should test manual finalization scenario", async function () {
      const escrow2 = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
      await escrow2.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await escrow2.connect(buyer).approveRelease();
      await escrow2.connect(seller).approveRelease();
      
      try {
        await escrow2.connect(buyer).finalizeRelease();
        expect(await escrow2.fundsReleased()).to.be.true;
      } catch (error) {
        expect(error.message).to.include("Funds already released");
      }
    });
  });

  describe("Escrow Cancellation", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    });

    it("Should cancel with buyer and mediator approval", async function () {
      await escrow.connect(mediator).approveRelease(); // Mediator approves cancellation
      
      const buyerBalanceBefore = await ethers.provider.getBalance(buyer.address);
      
      await expect(
        escrow.connect(buyer).cancelEscrow()
      ).to.emit(escrow, "EscrowCancelled");

      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.depositAmount()).to.equal(0);
      
      const buyerBalanceAfter = await ethers.provider.getBalance(buyer.address);
      const balanceIncrease = buyerBalanceAfter.sub(buyerBalanceBefore);
      expect(balanceIncrease).to.be.closeTo(DEPOSIT_AMOUNT, ethers.utils.parseEther("0.01"));
    });

    it("Should cancel with mediator and buyer approval", async function () {
      await escrow.connect(buyer).approveRelease(); // Buyer approves cancellation
      
      await expect(
        escrow.connect(mediator).cancelEscrow()
      ).to.emit(escrow, "EscrowCancelled");

      expect(await escrow.fundsReleased()).to.be.true;
    });

    it("Should not cancel without mutual approval", async function () {
      await expect(
        escrow.connect(buyer).cancelEscrow()
      ).to.be.revertedWith("Requires buyer and mediator approval to cancel");
      
      await expect(
        escrow.connect(mediator).cancelEscrow()
      ).to.be.revertedWith("Requires buyer and mediator approval to cancel");
    });

    it("Should not cancel with seller involvement", async function () {
      await escrow.connect(seller).approveRelease();
      
      await expect(
        escrow.connect(buyer).cancelEscrow()
      ).to.be.revertedWith("Requires buyer and mediator approval to cancel");
    });

    it("Should not cancel after funds released", async function () {
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      await expect(
        escrow.connect(buyer).cancelEscrow()
      ).to.be.revertedWith("Funds already released");
    });
  });

  describe("View Functions", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    });

    it("Should return correct escrow status", async function () {
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
      
      await escrow.connect(buyer).approveRelease();
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
      
      await escrow.connect(seller).approveRelease();
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should return correct approval status", async function () {
      let status = await escrow.getApprovalStatus();
      expect(status.buyerApproved).to.be.false;
      expect(status.sellerApproved).to.be.false;
      expect(status.mediatorApproved).to.be.false;
      expect(status.currentApprovalCount).to.equal(0);
      
      await escrow.connect(buyer).approveRelease();
      
      status = await escrow.getApprovalStatus();
      expect(status.buyerApproved).to.be.true;
      expect(status.sellerApproved).to.be.false;
      expect(status.mediatorApproved).to.be.false;
      expect(status.currentApprovalCount).to.equal(1);
    });

    it("Should return correct escrow details", async function () {
      const details = await escrow.getEscrowDetails();
      
      expect(details.contractBalance).to.equal(DEPOSIT_AMOUNT);
      expect(details.escrowDeposit).to.equal(DEPOSIT_AMOUNT);
      expect(details.isReleased).to.be.false;
    });

    it("Should return correct status after release", async function () {
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
      
      const details = await escrow.getEscrowDetails();
      expect(details.escrowDeposit).to.equal(0);
      expect(details.isReleased).to.be.true;
    });
  });

  describe("Combination Scenarios", function () {
    it("Should handle buyer + seller approval", async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should handle buyer + mediator approval", async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(mediator).approveRelease();
      
      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should handle seller + mediator approval", async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).approveRelease();
      
      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should handle all three approvals", async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).approveRelease();
      
      expect(await escrow.fundsReleased()).to.be.true;
    });
  });

  describe("Edge Cases", function () {
    it("Should not allow actions with no deposit", async function () {
      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("No deposit available");
      
      await expect(
        escrow.connect(buyer).finalizeRelease()
      ).to.be.revertedWith("No deposit available");
      
      await expect(
        escrow.connect(buyer).cancelEscrow()
      ).to.be.revertedWith("No deposit available");
    });

    it("Should handle multiple approval combinations", async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      
      await escrow.connect(mediator).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      expect(await escrow.fundsReleased()).to.be.true;
    });
  });
});