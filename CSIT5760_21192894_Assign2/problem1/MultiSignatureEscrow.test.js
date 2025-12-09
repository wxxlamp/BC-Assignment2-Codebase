const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSignatureEscrow", function () {
  let MultiSignatureEscrow;
  let escrow;
  let buyer, seller, mediator, other;
  
  const depositAmount = ethers.parseEther("1.0");

  beforeEach(async function () {
    [buyer, seller, mediator, other] = await ethers.getSigners();
    
    MultiSignatureEscrow = await ethers.getContractFactory("MultiSignatureEscrow");
    escrow = await MultiSignatureEscrow.deploy(
      buyer.address,
      seller.address, 
      mediator.address
    );
  });

  // Unit Tests
  describe("Deployment and Initialization", function () {
    it("Should set participant addresses correctly", async function () {
      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
    });

    it("Should reject invalid addresses", async function () {
      await expect(
        MultiSignatureEscrow.deploy(
          ethers.ZeroAddress,
          seller.address,
          mediator.address
        )
      ).to.be.revertedWith("Invalid address.");
    });

    it("Should reject duplicate addresses", async function () {
      await expect(
        MultiSignatureEscrow.deploy(
          buyer.address,
          buyer.address,
          mediator.address
        )
      ).to.be.revertedWith("Addresses must be unique.");
    });
  });

  describe("Deposit Functionality", function () {
    it("Should allow buyer to deposit", async function () {
      await expect(
        escrow.connect(buyer).deposit({ value: depositAmount })
      ).to.emit(escrow, "Deposited");
      
      expect(await escrow.depositAmount()).to.equal(depositAmount);
    });

    it("Should reject non-buyer deposits", async function () {
      await expect(
        escrow.connect(seller).deposit({ value: depositAmount })
      ).to.be.revertedWith("Only buyer can deposit.");
    });

    it("Should reject zero amount deposits", async function () {
      await expect(
        escrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("Deposit amount must be greater than 0.");
    });

    it("Should prevent duplicate deposits", async function () {
      await escrow.connect(buyer).deposit({ value: depositAmount });
      
      await expect(
        escrow.connect(buyer).deposit({ value: depositAmount })
      ).to.be.revertedWith("Deposit already made.");
    });
  });

  describe("Approval Functionality", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: depositAmount });
    });

    it("Should allow participants to approve", async function () {
      await expect(escrow.connect(buyer).approveRelease())
        .to.emit(escrow, "Approved");
      const [buyerApproved] = await escrow.getApprovalStatus();
      expect(buyerApproved).to.be.true;
    });

    it("Should reject non-participant approvals", async function () {
      await expect(
        escrow.connect(other).approveRelease()
      ).to.be.revertedWith("Only buyer, seller, or mediator can call this function.");
    });

    it("Should prevent duplicate approvals", async function () {
      await escrow.connect(buyer).approveRelease();
      
      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Buyer has already approved.");
    });

    it("Should limit to maximum two approvals", async function () {
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await expect(
        escrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("Maximum of 2 approvals already reached.");
    });
  });

  describe("Fund Release Functionality", function () {
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: depositAmount });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
    });

    it("Should allow participants to release funds", async function () {
      const sellerInitialBalance = await ethers.provider.getBalance(seller.address);
      
      await expect(escrow.connect(buyer).finalizeRelease())
        .to.emit(escrow, "Released");
      
      const sellerFinalBalance = await ethers.provider.getBalance(seller.address);
      expect(sellerFinalBalance - sellerInitialBalance).to.be.closeTo(
        depositAmount,
        ethers.parseEther("0.01")
      );
    });

    it("Should reject non-participant fund releases", async function () {
      await expect(
        escrow.connect(other).finalizeRelease()
      ).to.be.revertedWith("Only buyer, seller, or mediator can call this function.");
    });

    it("Should prevent duplicate releases", async function () {
      await escrow.connect(buyer).finalizeRelease();
      
      await expect(
        escrow.connect(buyer).finalizeRelease()
      ).to.be.revertedWith("Funds have already been released.");
    });

    it("Should reject releases with insufficient approvals", async function () {
      const escrow2 = await MultiSignatureEscrow.deploy(
        buyer.address,
        seller.address,
        mediator.address
      );
      await escrow2.connect(buyer).deposit({ value: depositAmount });
      await escrow2.connect(buyer).approveRelease();
      
      await expect(
        escrow2.connect(buyer).finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals.");
    });
  });

  describe("Status Queries", function () {
    it("Should return Pending status correctly", async function () {
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
    });

    it("Should return Approved status correctly", async function () {
      await escrow.connect(buyer).deposit({ value: depositAmount });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      
      expect(await escrow.getEscrowStatus()).to.equal("Approved");
    });

    it("Should return Funds Released status correctly", async function () {
      await escrow.connect(buyer).deposit({ value: depositAmount });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.connect(buyer).finalizeRelease();
      
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });
  });

  // Integration Tests
  describe("Complete Flow Integration Test", function () {
    it("Should complete the full escrow process", async function () {
      // 1. Check initial status
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
      
      // 2. Deposit
      await escrow.connect(buyer).deposit({ value: depositAmount });
      expect(await escrow.depositAmount()).to.equal(depositAmount);
      
      // 3. Approve
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      expect(await escrow.getEscrowStatus()).to.equal("Approved");
      
      // 4. Release funds
      const sellerInitialBalance = await ethers.provider.getBalance(seller.address);
      await escrow.connect(mediator).finalizeRelease();
      const sellerFinalBalance = await ethers.provider.getBalance(seller.address);
      
      // 5. Verify final status
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
      expect(sellerFinalBalance - sellerInitialBalance).to.be.closeTo(
        depositAmount,
        ethers.parseEther("0.01")
      );
    });
  });
});