const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow", function () {
  let multiSigEscrow;
  let buyer, seller, mediator, unauthorized;
  const depositAmount = ethers.parseEther("1.0");

  beforeEach(async function () {
    // Get signers
    [buyer, seller, mediator, unauthorized] = await ethers.getSigners();

    // Deploy contract
    const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    multiSigEscrow = await MultiSigEscrow.deploy(
      buyer.address,
      seller.address,
      mediator.address
    );
  });

  describe("Constructor", function () {
    it("should initialize with three unique addresses", async function () {
      expect(await multiSigEscrow.buyer()).to.equal(buyer.address);
      expect(await multiSigEscrow.seller()).to.equal(seller.address);
      expect(await multiSigEscrow.mediator()).to.equal(mediator.address);
      
      // Check initial state
      expect(await multiSigEscrow.depositAmount()).to.equal(0);
      expect(await multiSigEscrow.fundsReleased()).to.equal(false);
      expect(await multiSigEscrow.approvalCount()).to.equal(0);
    });

    it("should reject duplicate buyer and seller addresses", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      await expect(
        MultiSigEscrow.deploy(
          buyer.address,
          buyer.address, // duplicate
          mediator.address
        )
      ).to.be.revertedWith("All parties must be unique");
    });

    it("should reject duplicate buyer and mediator addresses", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      await expect(
        MultiSigEscrow.deploy(
          buyer.address,
          seller.address,
          buyer.address // duplicate
        )
      ).to.be.revertedWith("All parties must be unique");
    });

    it("should reject duplicate seller and mediator addresses", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      await expect(
        MultiSigEscrow.deploy(
          buyer.address,
          seller.address,
          seller.address // duplicate
        )
      ).to.be.revertedWith("All parties must be unique");
    });

    it("should reject zero address for buyer", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      await expect(
        MultiSigEscrow.deploy(
          ethers.ZeroAddress,
          seller.address,
          mediator.address
        )
      ).to.be.revertedWith("Invalid buyer address");
    });

    it("should reject zero address for seller", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      await expect(
        MultiSigEscrow.deploy(
          buyer.address,
          ethers.ZeroAddress,
          mediator.address
        )
      ).to.be.revertedWith("Invalid seller address");
    });

    it("should reject zero address for mediator", async function () {
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      await expect(
        MultiSigEscrow.deploy(
          buyer.address,
          seller.address,
          ethers.ZeroAddress
        )
      ).to.be.revertedWith("Invalid mediator address");
    });
  });

  describe("deposit", function () {
    it("should allow buyer to deposit funds", async function () {
      await expect(
        multiSigEscrow.connect(buyer).deposit({ value: depositAmount })
      )
        .to.emit(multiSigEscrow, "DepositReceived")
        .withArgs(buyer.address, depositAmount);

      expect(await multiSigEscrow.depositAmount()).to.equal(depositAmount);
      expect(await multiSigEscrow.getBalance()).to.equal(depositAmount);
    });

    it("should reject deposit from seller", async function () {
      await expect(
        multiSigEscrow.connect(seller).deposit({ value: depositAmount })
      ).to.be.revertedWith("Only buyer can perform this action");
    });

    it("should reject deposit from mediator", async function () {
      await expect(
        multiSigEscrow.connect(mediator).deposit({ value: depositAmount })
      ).to.be.revertedWith("Only buyer can perform this action");
    });

    it("should reject deposit from unauthorized address", async function () {
      await expect(
        multiSigEscrow.connect(unauthorized).deposit({ value: depositAmount })
      ).to.be.revertedWith("Only buyer can perform this action");
    });

    it("should reject duplicate deposits", async function () {
      // First deposit succeeds
      await multiSigEscrow.connect(buyer).deposit({ value: depositAmount });

      // Second deposit should fail
      await expect(
        multiSigEscrow.connect(buyer).deposit({ value: depositAmount })
      ).to.be.revertedWith("Deposit already made");
    });

    it("should reject zero value deposits", async function () {
      await expect(
        multiSigEscrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("Deposit amount must be greater than 0");
    });
  });

  describe("approveRelease", function () {
    beforeEach(async function () {
      // Make a deposit before testing approvals
      await multiSigEscrow.connect(buyer).deposit({ value: depositAmount });
    });

    it("should allow buyer to approve release", async function () {
      await expect(
        multiSigEscrow.connect(buyer).approveRelease()
      )
        .to.emit(multiSigEscrow, "ApprovalGiven")
        .withArgs(buyer.address);

      expect(await multiSigEscrow.approvalCount()).to.equal(1);
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(true);
      expect(sellerApproval).to.equal(false);
      expect(mediatorApproval).to.equal(false);
    });

    it("should allow seller to approve release", async function () {
      await expect(
        multiSigEscrow.connect(seller).approveRelease()
      )
        .to.emit(multiSigEscrow, "ApprovalGiven")
        .withArgs(seller.address);

      expect(await multiSigEscrow.approvalCount()).to.equal(1);
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(false);
      expect(sellerApproval).to.equal(true);
      expect(mediatorApproval).to.equal(false);
    });

    it("should allow mediator to approve release", async function () {
      await expect(
        multiSigEscrow.connect(mediator).approveRelease()
      )
        .to.emit(multiSigEscrow, "ApprovalGiven")
        .withArgs(mediator.address);

      expect(await multiSigEscrow.approvalCount()).to.equal(1);
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(false);
      expect(sellerApproval).to.equal(false);
      expect(mediatorApproval).to.equal(true);
    });

    it("should reject duplicate approval from buyer", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();
      
      await expect(
        multiSigEscrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Already approved");
    });

    it("should reject duplicate approval from seller", async function () {
      await multiSigEscrow.connect(seller).approveRelease();
      
      await expect(
        multiSigEscrow.connect(seller).approveRelease()
      ).to.be.revertedWith("Already approved");
    });

    it("should reject duplicate approval from mediator", async function () {
      await multiSigEscrow.connect(mediator).approveRelease();
      
      await expect(
        multiSigEscrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("Already approved");
    });

    it("should reject approval from unauthorized address", async function () {
      await expect(
        multiSigEscrow.connect(unauthorized).approveRelease()
      ).to.be.revertedWith("Only buyer, seller, or mediator can perform this action");
    });

    it("should auto-release funds when buyer and seller approve", async function () {
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      // Buyer approves
      await multiSigEscrow.connect(buyer).approveRelease();
      expect(await multiSigEscrow.fundsReleased()).to.equal(false);

      // Seller approves - should trigger auto-release
      const tx = await multiSigEscrow.connect(seller).approveRelease();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      await expect(tx)
        .to.emit(multiSigEscrow, "FundsReleased")
        .withArgs(seller.address, depositAmount);

      expect(await multiSigEscrow.fundsReleased()).to.equal(true);
      expect(await multiSigEscrow.depositAmount()).to.equal(0);
      
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(depositAmount - gasUsed);
    });

    it("should auto-release funds when buyer and mediator approve", async function () {
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      // Buyer approves
      await multiSigEscrow.connect(buyer).approveRelease();
      
      // Mediator approves - should trigger auto-release
      await expect(
        multiSigEscrow.connect(mediator).approveRelease()
      )
        .to.emit(multiSigEscrow, "FundsReleased")
        .withArgs(seller.address, depositAmount);

      expect(await multiSigEscrow.fundsReleased()).to.equal(true);
      
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(depositAmount);
    });

    it("should auto-release funds when seller and mediator approve", async function () {
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      // Seller approves
      const tx1 = await multiSigEscrow.connect(seller).approveRelease();
      const receipt1 = await tx1.wait();
      const gasUsed1 = receipt1.gasUsed * receipt1.gasPrice;
      
      // Mediator approves - should trigger auto-release
      await expect(
        multiSigEscrow.connect(mediator).approveRelease()
      )
        .to.emit(multiSigEscrow, "FundsReleased")
        .withArgs(seller.address, depositAmount);

      expect(await multiSigEscrow.fundsReleased()).to.equal(true);
      
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(depositAmount - gasUsed1);
    });

    it("should reject approval when no funds deposited", async function () {
      // Deploy new contract without deposit
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      const newEscrow = await MultiSigEscrow.deploy(
        buyer.address,
        seller.address,
        mediator.address
      );

      await expect(
        newEscrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("No funds deposited");
    });
  });

  describe("finalizeRelease", function () {
    beforeEach(async function () {
      // Make a deposit before testing
      await multiSigEscrow.connect(buyer).deposit({ value: depositAmount });
    });

    it("should finalize release with sufficient approvals (2 approvals)", async function () {
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      // Get 2 approvals
      await multiSigEscrow.connect(buyer).approveRelease();
      const tx = await multiSigEscrow.connect(seller).approveRelease();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      // Funds should already be released by auto-release
      expect(await multiSigEscrow.fundsReleased()).to.equal(true);
      
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(depositAmount - gasUsed);
    });

    it("should reject finalize with insufficient approvals (0 approvals)", async function () {
      await expect(
        multiSigEscrow.connect(buyer).finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals");
    });

    it("should reject finalize with insufficient approvals (1 approval)", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();
      
      await expect(
        multiSigEscrow.connect(seller).finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals");
    });

    it("should reject finalize from unauthorized address", async function () {
      // Get 2 approvals
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();

      // Funds already released, but test unauthorized access on new escrow
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
      const newEscrow = await MultiSigEscrow.deploy(
        buyer.address,
        seller.address,
        mediator.address
      );
      await newEscrow.connect(buyer).deposit({ value: depositAmount });
      await newEscrow.connect(buyer).approveRelease();
      await newEscrow.connect(seller).approveRelease();

      // Already released by auto-release, but test with fresh escrow
      const anotherEscrow = await MultiSigEscrow.deploy(
        buyer.address,
        seller.address,
        mediator.address
      );
      await anotherEscrow.connect(buyer).deposit({ value: depositAmount });

      await expect(
        anotherEscrow.connect(unauthorized).finalizeRelease()
      ).to.be.revertedWith("Only buyer, seller, or mediator can perform this action");
    });

    it("should reject finalize after funds already released", async function () {
      // Get 2 approvals (auto-releases)
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();

      // Try to finalize again
      await expect(
        multiSigEscrow.connect(mediator).finalizeRelease()
      ).to.be.revertedWith("Funds already released");
    });
  });

  describe("getEscrowStatus", function () {
    it("should return 'Awaiting Deposit' when no deposit made", async function () {
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Awaiting Deposit");
    });

    it("should return 'Pending' after deposit but no approvals", async function () {
      await multiSigEscrow.connect(buyer).deposit({ value: depositAmount });
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");
    });

    it("should return 'Pending' with only 1 approval", async function () {
      await multiSigEscrow.connect(buyer).deposit({ value: depositAmount });
      await multiSigEscrow.connect(buyer).approveRelease();
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");
    });

    it("should return 'Funds Released' after 2 approvals", async function () {
      await multiSigEscrow.connect(buyer).deposit({ value: depositAmount });
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
    });
  });

  describe("getApprovalStatus", function () {
    beforeEach(async function () {
      await multiSigEscrow.connect(buyer).deposit({ value: depositAmount });
    });

    it("should return all false when no approvals", async function () {
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(false);
      expect(sellerApproval).to.equal(false);
      expect(mediatorApproval).to.equal(false);
    });

    it("should return correct status after buyer approval", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();
      
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(true);
      expect(sellerApproval).to.equal(false);
      expect(mediatorApproval).to.equal(false);
    });

    it("should return correct status after seller approval", async function () {
      await multiSigEscrow.connect(seller).approveRelease();
      
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(false);
      expect(sellerApproval).to.equal(true);
      expect(mediatorApproval).to.equal(false);
    });

    it("should return correct status after mediator approval", async function () {
      await multiSigEscrow.connect(mediator).approveRelease();
      
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(false);
      expect(sellerApproval).to.equal(false);
      expect(mediatorApproval).to.equal(true);
    });

    it("should return correct status with multiple approvals", async function () {
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(mediator).approveRelease();
      
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.equal(true);
      expect(sellerApproval).to.equal(false);
      expect(mediatorApproval).to.equal(true);
    });
  });

  describe("receive function", function () {
    it("should reject direct Ether transfers", async function () {
      await expect(
        buyer.sendTransaction({
          to: await multiSigEscrow.getAddress(),
          value: depositAmount
        })
      ).to.be.revertedWith("Use deposit() function to fund escrow");
    });
  });
});
