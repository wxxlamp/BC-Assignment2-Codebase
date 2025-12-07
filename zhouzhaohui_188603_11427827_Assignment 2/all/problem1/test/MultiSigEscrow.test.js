const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");

describe("MultiSigEscrow", function () {
  async function deployMultiSigEscrowFixture() {
    const [buyer, seller, mediator, other] = await ethers.getSigners();
    
    const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    const escrow = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
    
    return { escrow, buyer, seller, mediator, other };
  }

  describe("Deployment", function () {
    it("Should set the correct participants", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployMultiSigEscrowFixture);
      
      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
    });

    it("Should fail with zero address for buyer", async function () {
      const [, seller, mediator] = await ethers.getSigners();
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      
      await expect(
        MultiSigEscrow.deploy(ethers.ZeroAddress, seller.address, mediator.address)
      ).to.be.revertedWith("Buyer address cannot be zero");
    });

    it("Should fail with zero address for seller", async function () {
      const [buyer, , mediator] = await ethers.getSigners();
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      
      await expect(
        MultiSigEscrow.deploy(buyer.address, ethers.ZeroAddress, mediator.address)
      ).to.be.revertedWith("Seller address cannot be zero");
    });

    it("Should fail with zero address for mediator", async function () {
      const [buyer, seller] = await ethers.getSigners();
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      
      await expect(
        MultiSigEscrow.deploy(buyer.address, seller.address, ethers.ZeroAddress)
      ).to.be.revertedWith("Mediator address cannot be zero");
    });

    it("Should fail when buyer and seller are the same", async function () {
      const [buyer, mediator] = await ethers.getSigners();
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      
      await expect(
        MultiSigEscrow.deploy(buyer.address, buyer.address, mediator.address)
      ).to.be.revertedWith("All parties must be different addresses");
    });
  });

  describe("Deposit", function () {
    it("Should allow buyer to deposit funds", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      const depositAmount = ethers.parseEther("1");
      
      await expect(
        escrow.connect(buyer).deposit({ value: depositAmount })
      ).to.emit(escrow, "DepositReceived")
        .withArgs(buyer.address, depositAmount);
      
      expect(await escrow.escrowAmount()).to.equal(depositAmount);
    });

    it("Should fail when non-buyer tries to deposit", async function () {
      const { escrow, seller } = await loadFixture(deployMultiSigEscrowFixture);
      
      await expect(
        escrow.connect(seller).deposit({ value: ethers.parseEther("1") })
      ).to.be.revertedWith("Only buyer can deposit");
    });

    it("Should fail with zero deposit amount", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await expect(
        escrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("Deposit amount must be greater than zero");
    });

    it("Should fail when deposit is made twice", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      
      await expect(
        escrow.connect(buyer).deposit({ value: ethers.parseEther("1") })
      ).to.be.revertedWith("Deposit already made");
    });
  });

  describe("Approval", function () {
    it("Should allow buyer to approve release", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      
      await expect(escrow.connect(buyer).approveRelease())
        .to.emit(escrow, "ApprovalReceived");
      
      expect(await escrow.buyerApproved()).to.be.true;
      expect(await escrow.approvalCount()).to.equal(1);
    });

    it("Should allow seller to approve release", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      
      await expect(escrow.connect(seller).approveRelease())
        .to.emit(escrow, "ApprovalReceived");
      
      expect(await escrow.sellerApproved()).to.be.true;
      expect(await escrow.approvalCount()).to.equal(1);
    });

    it("Should allow mediator to approve release", async function () {
      const { escrow, buyer, mediator } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      
      await expect(escrow.connect(mediator).approveRelease())
        .to.emit(escrow, "ApprovalReceived");
      
      expect(await escrow.mediatorApproved()).to.be.true;
      expect(await escrow.approvalCount()).to.equal(1);
    });

    it("Should fail when non-participant tries to approve", async function () {
      const { escrow, buyer, other } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      
      await expect(
        escrow.connect(other).approveRelease()
      ).to.be.revertedWith("Only buyer, seller, or mediator can perform this action");
    });

    it("Should fail when approving without deposit", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("No escrow deposit found");
    });

    it("Should fail when same party approves twice", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      
      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("You have already approved");
    });
  });

  describe("Fund Release", function () {
    it("Should automatically release funds with 2 approvals (buyer + seller)", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployMultiSigEscrowFixture);
      
      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });
      
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      
      await escrow.connect(buyer).approveRelease();
      
      await expect(escrow.connect(seller).approveRelease())
        .to.emit(escrow, "FundsReleased")
        .withArgs(seller.address, depositAmount);
      
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      
      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.approvalCount()).to.equal(2);
      expect(sellerBalanceAfter).to.be.gt(sellerBalanceBefore);
    });

    it("Should automatically release funds with 2 approvals (buyer + mediator)", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployMultiSigEscrowFixture);
      
      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });
      
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(mediator).approveRelease();
      
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      
      expect(await escrow.fundsReleased()).to.be.true;
      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(depositAmount);
    });

    it("Should automatically release funds with 2 approvals (seller + mediator)", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployMultiSigEscrowFixture);
      
      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });
      
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).approveRelease();
      
      expect(await escrow.fundsReleased()).to.be.true;
    });

    it("Should fail to finalize with less than 2 approvals", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      
      await expect(
        escrow.finalizeRelease()
      ).to.be.revertedWith("Need at least 2 approvals");
    });

    it("Should fail to approve after funds released", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      await expect(
        escrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("Funds already released");
    });
  });

  describe("Status Queries", function () {
    it("Should return correct status for pending escrow", async function () {
      const { escrow } = await loadFixture(deployMultiSigEscrowFixture);
      
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
    });

    it("Should return correct status after deposit", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
    });

    it("Should return correct status after one approval", async function () {
      const { escrow, buyer } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      
      expect(await escrow.getEscrowStatus()).to.equal("Approved");
    });

    it("Should return correct status after funds released", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployMultiSigEscrowFixture);
      
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should return correct escrow details", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployMultiSigEscrowFixture);
      
      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });
      await escrow.connect(buyer).approveRelease();
      
      const [amount, count, buyerApp, sellerApp, mediatorApp, released] = await escrow.getEscrowDetails();
      
      expect(amount).to.equal(depositAmount);
      expect(count).to.equal(1);
      expect(buyerApp).to.be.true;
      expect(sellerApp).to.be.false;
      expect(mediatorApp).to.be.false;
      expect(released).to.be.false;
    });
  });

  describe("Integration Tests", function () {
    it("Should handle complete escrow workflow successfully", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployMultiSigEscrowFixture);
      
      // Buyer deposits
      const depositAmount = ethers.parseEther("2.5");
      await escrow.connect(buyer).deposit({ value: depositAmount });
      expect(await escrow.escrowAmount()).to.equal(depositAmount);
      
      // Check initial status
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
      
      // Buyer approves
      await escrow.connect(buyer).approveRelease();
      expect(await escrow.approvalCount()).to.equal(1);
      
      // Seller approves and funds are released
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      const tx = await escrow.connect(seller).approveRelease();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      
      // Verify release
      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.approvalCount()).to.equal(2);
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
      
      // Seller should have received the deposit (minus gas if they were the one calling)
      // Since seller called approveRelease, they paid gas
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + depositAmount - gasUsed);
    });

    it("Should handle mediator-involved dispute resolution", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployMultiSigEscrowFixture);
      
      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });
      
      // Seller and mediator approve (buyer doesn't)
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).approveRelease();
      
      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.approvalCount()).to.equal(2);
    });
  });
});
