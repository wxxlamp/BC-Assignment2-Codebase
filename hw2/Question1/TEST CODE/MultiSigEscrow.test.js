const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow (Functional Tests Only)", function () {
  let MultiSigEscrow;
  let escrow;
  let buyer, seller, mediator, attacker;

  beforeEach(async function () {
    [_, buyer, seller, mediator, attacker] = await ethers.getSigners();

    MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    escrow = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
    await escrow.waitForDeployment();
  });

  it("Should deploy with correct roles and initial state", async function () {
    expect(await escrow.buyer()).to.equal(buyer.address);
    expect(await escrow.seller()).to.equal(seller.address);
    expect(await escrow.mediator()).to.equal(mediator.address);
    expect(await escrow.currentState()).to.equal(0); // Pending
    expect(await escrow.escrowAmount()).to.equal(0n);
  });

  it("Should allow buyer to deposit ETH via deposit()", async function () {
    const amount = ethers.parseEther("1");
    await expect(escrow.connect(buyer).deposit({ value: amount }))
      .to.emit(escrow, "FundsDeposited")
      .withArgs(buyer.address, amount);

    expect(await escrow.escrowAmount()).to.equal(amount);
  });

  it("Should allow buyer to deposit via receive()", async function () {
    const amount = ethers.parseEther("0.5");
    await expect(
      buyer.sendTransaction({ to: await escrow.getAddress(), value: amount })
    )
      .to.emit(escrow, "FundsDeposited")
      .withArgs(buyer.address, amount);

    expect(await escrow.escrowAmount()).to.equal(amount);
  });

  it("Should reject deposits from non-buyer", async function () {
    await expect(
      escrow.connect(attacker).deposit({ value: ethers.parseEther("1") })
    ).to.be.revertedWith("Only buyer can call");

    await expect(
      attacker.sendTransaction({ to: await escrow.getAddress(), value: ethers.parseEther("1") })
    ).to.be.revertedWith("Only buyer can deposit via this function");
  });

  it("Should require positive deposit amount", async function () {
    await expect(escrow.connect(buyer).deposit({ value: 0 }))
      .to.be.revertedWith("Must deposit ETH");
  });

  it("Should allow any participant to approve release", async function () {
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(mediator).approveRelease();

    expect(await escrow.approvalCount()).to.equal(2);
    expect(await escrow.currentState()).to.equal(1); // Approved
  });

  it("Should not allow duplicate approval", async function () {
    await escrow.connect(buyer).approveRelease();
    await expect(escrow.connect(buyer).approveRelease())
      .to.be.revertedWith("Already approved");
  });

  it("Should reject approval from non-participant", async function () {
    await expect(escrow.connect(attacker).approveRelease())
      .to.be.revertedWith("Only participant can call");
  });

  it("Should not approve with only one signature", async function () {
    await escrow.connect(buyer).approveRelease();
    expect(await escrow.currentState()).to.equal(0); // Still Pending
  });

  it("Should release funds when in Approved state", async function () {
    const depositAmount = ethers.parseEther("2");
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(mediator).approveRelease(); // Now Approved

    const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
    const tx = await escrow.finalizeRelease();
    const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

    // Seller receives full amount; gas is paid by caller, not seller
    expect(sellerBalanceAfter).to.equal(sellerBalanceBefore + depositAmount);

    expect(await escrow.escrowAmount()).to.equal(0n);
    expect(await escrow.currentState()).to.equal(2); // FundsReleased
    await expect(tx).to.emit(escrow, "FundsReleased").withArgs(seller.address, depositAmount);
  });

  it("Should reject finalizeRelease if not in Approved state", async function () {
    // Still Pending
    await expect(escrow.finalizeRelease()).to.be.revertedWith("Invalid state");
  });

  it("Should reject finalizeRelease if no funds", async function () {
    const emptyEscrow = await MultiSigEscrow.deploy(buyer.address, seller.address, mediator.address);
    await emptyEscrow.connect(buyer).approveRelease();
    await emptyEscrow.connect(mediator).approveRelease(); // Approved but 0 balance
    await expect(emptyEscrow.finalizeRelease()).to.be.revertedWith("No funds to release");
  });

  it("Should return correct status strings", async function () {
    // Start: Pending
    expect(await escrow.getEscrowStatus()).to.equal("Pending");

    // Deposit (still Pending)
    await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });

    // Get two approvals → Approved
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(mediator).approveRelease();
    expect(await escrow.getEscrowStatus()).to.equal("Approved");

    // Finalize → Funds Released
    await escrow.finalizeRelease();
    expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
  });
});