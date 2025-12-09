const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow", function () {
  let multiSigEscrow;
  let buyer, seller, mediator, nonParticipant; // Test accounts
  const DEPOSIT_AMOUNT = ethers.utils.parseEther("0.5"); // Buyer deposits 0.5 ETH

  beforeEach(async function () {
    [buyer, seller, mediator, nonParticipant] = await ethers.getSigners();

    // Deploy contract with buyer, seller and mediator addresses
    const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    multiSigEscrow = await MultiSigEscrow.deploy(
      buyer.address,
      seller.address,
      mediator.address
    );
    await multiSigEscrow.deployed();
  });

  // Unit test 1: Verify participant addresses are set correctly
  it("should set buyer, seller, mediator correctly", async function () {
    expect(await multiSigEscrow.buyer()).to.equal(buyer.address);
    expect(await multiSigEscrow.seller()).to.equal(seller.address);
    expect(await multiSigEscrow.mediator()).to.equal(mediator.address);
  });

  // Unit test 2: Buyer can deposit funds successfully, escrow amount updates
  it("should allow buyer to deposit funds", async function () {
    const depositTx = await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    
    await expect(depositTx)
      .to.emit(multiSigEscrow, "FundsDeposited")
      .withArgs(buyer.address, DEPOSIT_AMOUNT);

    expect(await multiSigEscrow.escrowAmount()).to.equal(DEPOSIT_AMOUNT);
    expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending"); // Initial status is Pending
  });

  // Unit test 3: Non-buyer cannot deposit funds
  it("should reject deposit from non-buyer", async function () {
    await expect(
      multiSigEscrow.connect(seller).deposit({ value: DEPOSIT_AMOUNT })
    ).to.be.revertedWith("Only buyer can deposit");
  });

  // Unit test 4: Participant can only approve once
  it("should reject duplicate approval from same participant", async function () {
    // Deposit first
    await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

    // Buyer approves for the first time
    await multiSigEscrow.connect(buyer).approveRelease();
    expect(await multiSigEscrow.approvalCount()).to.equal(1);

    // Buyer's second approval is rejected
    await expect(
      multiSigEscrow.connect(buyer).approveRelease()
    ).to.be.revertedWith("Already approved");
  });

  // Integration test: Full workflow of deposit→2 approvals→release funds
  it("should release funds after 2 approvals", async function () {
    // 1. Buyer deposits 0.5 ETH
    await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    expect(await multiSigEscrow.escrowAmount()).to.equal(DEPOSIT_AMOUNT);

    // 2. Buyer and mediator approve release (2 approvals meet ≥2 condition)
    // Buyer approves
    await expect(multiSigEscrow.connect(buyer).approveRelease())
      .to.emit(multiSigEscrow, "ReleaseApproved")
      .withArgs(buyer.address, 1);
    // Mediator approves
    await expect(multiSigEscrow.connect(mediator).approveRelease())
      .to.emit(multiSigEscrow, "ReleaseApproved")
      .withArgs(mediator.address, 2);

    // 3. Verify status changes to "Approved"
    expect(await multiSigEscrow.getEscrowStatus()).to.equal("Approved");

    // 4. Execute fund release
    const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
    const releaseTx = await multiSigEscrow.connect(buyer).finalizeRelease();
    
    await expect(releaseTx)
      .to.emit(multiSigEscrow, "FundsReleased")
      .withArgs(seller.address, DEPOSIT_AMOUNT);

    // 5. Verify status and balance after fund release
    expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
    expect(await multiSigEscrow.escrowAmount()).to.equal(0); // Escrow amount is cleared
    const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
    expect(sellerBalanceAfter).to.be.gte(sellerBalanceBefore.add(DEPOSIT_AMOUNT)); // Consider gas fees, use gte
  });

  // Unit test 5: Cannot release funds with <2 approvals
  it("should reject fund release with <2 approvals", async function () {
    // 1. Buyer deposits
    await multiSigEscrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });

    // 2. Only 1 approval (seller)
    await multiSigEscrow.connect(seller).approveRelease();
    expect(await multiSigEscrow.approvalCount()).to.equal(1);

    // 3. Fund release is rejected
    await expect(
      multiSigEscrow.connect(buyer).finalizeRelease()
    ).to.be.revertedWith("Need at least 2 approvals");
  });
});