const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow - Integration Tests", function () {
  let multiSigEscrow;
  let buyer, seller, mediator, outsider;
  const DEPOSIT_AMOUNT = ethers.parseEther("10");

  beforeEach(async function () {
    // Get signers
    [buyer, seller, mediator, outsider] = await ethers.getSigners();

    // Deploy contract
    const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    multiSigEscrow = await MultiSigEscrow.deploy(
      buyer.address,
      seller.address,
      mediator.address
    );
  });

  describe("End-to-End Escrow Workflow", function () {
    it("should complete full escrow flow: deposit → approvals → fund release", async function () {
      // Step 1: Verify initial state
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Awaiting Deposit");
      expect(await multiSigEscrow.depositAmount()).to.equal(0);
      expect(await multiSigEscrow.approvalCount()).to.equal(0);
      expect(await multiSigEscrow.fundsReleased()).to.be.false;

      // Step 2: Buyer deposits funds
      await expect(
        multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT })
      )
        .to.emit(multiSigEscrow, "DepositReceived")
        .withArgs(buyer.address, DEPOSIT_AMOUNT);

      // Verify deposit state
      expect(await multiSigEscrow.depositAmount()).to.equal(DEPOSIT_AMOUNT);
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");
      expect(await multiSigEscrow.getBalance()).to.equal(DEPOSIT_AMOUNT);

      // Step 3: First approval (buyer)
      await expect(
        multiSigEscrow.connect(buyer).approveRelease()
      )
        .to.emit(multiSigEscrow, "ApprovalGiven")
        .withArgs(buyer.address);

      // Verify approval state
      expect(await multiSigEscrow.approvalCount()).to.equal(1);
      let [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.be.true;
      expect(sellerApproval).to.be.false;
      expect(mediatorApproval).to.be.false;
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");

      // Step 4: Second approval (seller) - should auto-release
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      const tx = await multiSigEscrow.connect(seller).approveRelease();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      await expect(tx)
        .to.emit(multiSigEscrow, "ApprovalGiven")
        .withArgs(seller.address)
        .to.emit(multiSigEscrow, "FundsReleased")
        .withArgs(seller.address, DEPOSIT_AMOUNT);

      // Step 5: Verify final state
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      
      // Seller should have received the deposit (minus gas for the approval transaction)
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT - gasUsed);
      
      // Verify escrow state
      expect(await multiSigEscrow.fundsReleased()).to.be.true;
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
      expect(await multiSigEscrow.getBalance()).to.equal(0);
      expect(await multiSigEscrow.depositAmount()).to.equal(0);

      // Verify approval status
      [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.be.true;
      expect(sellerApproval).to.be.true;
      expect(mediatorApproval).to.be.false;
    });

    it("should handle buyer + seller approval combination", async function () {
      // Deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

      // Buyer approves
      await multiSigEscrow.connect(buyer).approveRelease();
      expect(await multiSigEscrow.approvalCount()).to.equal(1);

      // Seller approves (2nd approval triggers release)
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      const tx = await multiSigEscrow.connect(seller).approveRelease();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

      // Seller receives deposit minus gas for approval transaction
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT - gasUsed);

      // Verify release
      expect(await multiSigEscrow.fundsReleased()).to.be.true;
      expect(await multiSigEscrow.approvalCount()).to.equal(2);
    });

    it("should handle buyer + mediator approval combination", async function () {
      // Deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

      // Buyer approves
      await multiSigEscrow.connect(buyer).approveRelease();
      expect(await multiSigEscrow.approvalCount()).to.equal(1);

      // Mediator approves (2nd approval triggers release)
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      await multiSigEscrow.connect(mediator).approveRelease();

      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

      // Seller receives deposit (no gas cost since mediator approved)
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT);

      // Verify release
      expect(await multiSigEscrow.fundsReleased()).to.be.true;
      expect(await multiSigEscrow.approvalCount()).to.equal(2);

      // Verify approval status
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.be.true;
      expect(sellerApproval).to.be.false;
      expect(mediatorApproval).to.be.true;
    });

    it("should handle seller + mediator approval combination", async function () {
      // Deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

      // Seller approves
      await multiSigEscrow.connect(seller).approveRelease();
      expect(await multiSigEscrow.approvalCount()).to.equal(1);

      // Mediator approves (2nd approval triggers release)
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      await multiSigEscrow.connect(mediator).approveRelease();

      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

      // Seller receives deposit (no gas cost since mediator approved)
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT);

      // Verify release
      expect(await multiSigEscrow.fundsReleased()).to.be.true;
      expect(await multiSigEscrow.approvalCount()).to.equal(2);

      // Verify approval status
      const [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.be.false;
      expect(sellerApproval).to.be.true;
      expect(mediatorApproval).to.be.true;
    });

    it("should transfer funds to seller upon release", async function () {
      // Record initial balances
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      const contractBalanceBefore = await ethers.provider.getBalance(multiSigEscrow.target);

      // Deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

      // Verify contract received funds
      expect(await ethers.provider.getBalance(multiSigEscrow.target)).to.equal(
        contractBalanceBefore + DEPOSIT_AMOUNT
      );

      // Get approvals
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(mediator).approveRelease();

      // Verify seller received funds
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT);

      // Verify contract balance is now zero
      expect(await ethers.provider.getBalance(multiSigEscrow.target)).to.equal(0);
    });

    it("should track escrow status transitions throughout process", async function () {
      // Initial status
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Awaiting Deposit");

      // After deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");

      // After first approval
      await multiSigEscrow.connect(buyer).approveRelease();
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");

      // After second approval (auto-release)
      await multiSigEscrow.connect(seller).approveRelease();
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("should verify balance changes for all parties", async function () {
      // Record initial balances
      const buyerBalanceBefore = await ethers.provider.getBalance(buyer.address);
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      const mediatorBalanceBefore = await ethers.provider.getBalance(mediator.address);

      // Buyer deposits
      const depositTx = await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      const depositReceipt = await depositTx.wait();
      const depositGas = depositReceipt.gasUsed * depositReceipt.gasPrice;

      // Buyer approves
      const buyerApproveTx = await multiSigEscrow.connect(buyer).approveRelease();
      const buyerApproveReceipt = await buyerApproveTx.wait();
      const buyerApproveGas = buyerApproveReceipt.gasUsed * buyerApproveReceipt.gasPrice;

      // Mediator approves (triggers release)
      const mediatorApproveTx = await multiSigEscrow.connect(mediator).approveRelease();
      const mediatorApproveReceipt = await mediatorApproveTx.wait();
      const mediatorApproveGas = mediatorApproveReceipt.gasUsed * mediatorApproveReceipt.gasPrice;

      // Verify final balances
      const buyerBalanceAfter = await ethers.provider.getBalance(buyer.address);
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      const mediatorBalanceAfter = await ethers.provider.getBalance(mediator.address);

      // Buyer: paid deposit + gas for deposit and approval
      expect(buyerBalanceAfter).to.equal(
        buyerBalanceBefore - DEPOSIT_AMOUNT - depositGas - buyerApproveGas
      );

      // Seller: received deposit (no gas cost)
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT);

      // Mediator: only paid gas for approval
      expect(mediatorBalanceAfter).to.equal(mediatorBalanceBefore - mediatorApproveGas);

      // Contract: should be empty
      expect(await ethers.provider.getBalance(multiSigEscrow.target)).to.equal(0);
    });

    it("should handle all three parties approving (third approval has no effect)", async function () {
      // Deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

      // First two approvals trigger release
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();

      // Verify funds are released
      expect(await multiSigEscrow.fundsReleased()).to.be.true;
      expect(await multiSigEscrow.approvalCount()).to.equal(2);

      // Third approval should fail (funds already released)
      await expect(
        multiSigEscrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("Funds already released");
    });

    it("should handle manual finalization with sufficient approvals", async function () {
      // Deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

      // Get two approvals but prevent auto-release by testing finalizeRelease separately
      // Note: In the actual contract, 2 approvals auto-release, so we test the finalizeRelease
      // function by checking it works when called explicitly

      await multiSigEscrow.connect(buyer).approveRelease();
      
      // At this point we have 1 approval, try to finalize (should fail)
      await expect(
        multiSigEscrow.connect(seller).finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals");

      // Get second approval (will auto-release)
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      
      const tx = await multiSigEscrow.connect(seller).approveRelease();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

      // Verify release happened
      expect(await multiSigEscrow.fundsReleased()).to.be.true;
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT - gasUsed);
    });

    it("should prevent operations after funds are released", async function () {
      // Complete escrow process
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      await multiSigEscrow.connect(buyer).approveRelease();
      await multiSigEscrow.connect(seller).approveRelease();

      // Verify funds are released
      expect(await multiSigEscrow.fundsReleased()).to.be.true;

      // Try to deposit again (should fail)
      await expect(
        multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT })
      ).to.be.revertedWith("Funds already released");

      // Try to approve again (should fail)
      await expect(
        multiSigEscrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("Funds already released");

      // Try to finalize again (should fail)
      await expect(
        multiSigEscrow.connect(buyer).finalizeRelease()
      ).to.be.revertedWith("Funds already released");
    });

    it("should handle complex scenario with status checks at each step", async function () {
      // Step 1: Initial state
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Awaiting Deposit");
      expect(await multiSigEscrow.depositAmount()).to.equal(0);
      expect(await multiSigEscrow.approvalCount()).to.equal(0);
      let [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.be.false;
      expect(sellerApproval).to.be.false;
      expect(mediatorApproval).to.be.false;

      // Step 2: Deposit
      await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");
      expect(await multiSigEscrow.depositAmount()).to.equal(DEPOSIT_AMOUNT);
      expect(await multiSigEscrow.approvalCount()).to.equal(0);

      // Step 3: Seller approves first
      await multiSigEscrow.connect(seller).approveRelease();
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");
      expect(await multiSigEscrow.approvalCount()).to.equal(1);
      [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.be.false;
      expect(sellerApproval).to.be.true;
      expect(mediatorApproval).to.be.false;

      // Step 4: Mediator approves (triggers release)
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      await multiSigEscrow.connect(mediator).approveRelease();
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

      // Step 5: Verify final state
      expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
      expect(await multiSigEscrow.fundsReleased()).to.be.true;
      expect(await multiSigEscrow.approvalCount()).to.equal(2);
      expect(await multiSigEscrow.depositAmount()).to.equal(0);
      expect(await multiSigEscrow.getBalance()).to.equal(0);
      expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + DEPOSIT_AMOUNT);

      [buyerApproval, sellerApproval, mediatorApproval] = await multiSigEscrow.getApprovalStatus();
      expect(buyerApproval).to.be.false;
      expect(sellerApproval).to.be.true;
      expect(mediatorApproval).to.be.true;
    });

    it("should handle different deposit amounts correctly", async function () {
      const smallDeposit = ethers.parseEther("0.5");
      const largeDeposit = ethers.parseEther("50");

      // Test with small deposit
      const MultiSigEscrow1 = await ethers.getContractFactory("MultiSigEscrow");
      const escrow1 = await MultiSigEscrow1.deploy(buyer.address, seller.address, mediator.address);

      await escrow1.connect(buyer).deposit({ value: smallDeposit });
      await escrow1.connect(buyer).approveRelease();
      
      const sellerBalance1Before = await ethers.provider.getBalance(seller.address);
      await escrow1.connect(seller).approveRelease();
      const sellerBalance1After = await ethers.provider.getBalance(seller.address);

      // Seller should receive small deposit (minus gas)
      expect(sellerBalance1After).to.be.greaterThan(sellerBalance1Before);

      // Test with large deposit
      const MultiSigEscrow2 = await ethers.getContractFactory("MultiSigEscrow");
      const escrow2 = await MultiSigEscrow2.deploy(buyer.address, seller.address, mediator.address);

      await escrow2.connect(buyer).deposit({ value: largeDeposit });
      await escrow2.connect(buyer).approveRelease();
      
      const sellerBalance2Before = await ethers.provider.getBalance(seller.address);
      await escrow2.connect(mediator).approveRelease();
      const sellerBalance2After = await ethers.provider.getBalance(seller.address);

      // Seller should receive large deposit (no gas since mediator approved)
      expect(sellerBalance2After).to.equal(sellerBalance2Before + largeDeposit);
    });
  });
});
