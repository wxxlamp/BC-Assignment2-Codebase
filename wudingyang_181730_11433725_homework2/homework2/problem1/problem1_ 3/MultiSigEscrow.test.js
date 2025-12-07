const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow", function () {
  let MultiSigEscrow;
  let escrow;
  let buyer, seller, mediator, attacker;

  const depositAmount = ethers.parseEther("1.0"); // 1 ETH

  beforeEach(async function () {
    [buyer, seller, mediator, attacker] = await ethers.getSigners();

    MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    escrow = await MultiSigEscrow.deploy(
      buyer.address,
      seller.address,
      mediator.address
    );
    await escrow.waitForDeployment();
  });

  // ------------------ a) Unit & Integration Tests ------------------

  it("Should set correct immutable addresses", async function () {
    expect(await escrow.buyer()).to.equal(buyer.address);
    expect(await escrow.seller()).to.equal(seller.address);
    expect(await escrow.mediator()).to.equal(mediator.address);
  });

  it("Should revert if duplicate or zero addresses in constructor", async function () {
    await expect(
      MultiSigEscrow.deploy(buyer.address, buyer.address, mediator.address)
    ).to.be.revertedWith("Addresses must be distinct");

    await expect(
      MultiSigEscrow.deploy(ethers.ZeroAddress, seller.address, mediator.address)
    ).to.be.revertedWith("Addresses cannot be zero");
  });

  it("Should allow buyer to deposit funds", async function () {
    await expect(escrow.connect(buyer).deposit({ value: depositAmount }))
      .to.emit(escrow, "FundsDeposited")
      .withArgs(buyer.address, depositAmount);

    expect(await ethers.provider.getBalance(escrow)).to.equal(depositAmount);
  });

  it("Should prevent non-buyer from depositing", async function () {
    await expect(
      escrow.connect(seller).deposit({ value: depositAmount })
    ).to.be.revertedWith("Unauthorized: Not the buyer");
  });

  it("Should prevent double deposit", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await expect(
      escrow.connect(buyer).deposit({ value: depositAmount })
    ).to.be.revertedWith("Funds already deposited");
  });

  it("Should allow any participant to approve release (only once)", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });

    await expect(escrow.connect(buyer).approveRelease())
      .to.emit(escrow, "ReleaseApproved")
      .withArgs(buyer.address);

    await expect(escrow.connect(buyer).approveRelease())
      .to.be.revertedWith("You have already approved release");
  });

  it("Should not allow non-participant to approve", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await expect(escrow.connect(attacker).approveRelease())
      .to.be.revertedWith("Unauthorized: Not a participant");
  });

  it("Should reach APPROVED status after 2 approvals", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    expect(await escrow.getEscrowStatus()).to.equal("Approved");
    expect(await escrow.getApprovalCount()).to.equal(2);
  });

  it("Should release funds to seller when finalized", async function () {
    const sellerInitialBalance = await ethers.provider.getBalance(seller.address);

    await escrow.connect(buyer).deposit({ value: depositAmount });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(mediator).approveRelease(); // 2 approvals → Approved

    await expect(escrow.finalizeRelease())
      .to.emit(escrow, "FundsReleased")
      .withArgs(seller.address, depositAmount);

    const sellerFinalBalance = await ethers.provider.getBalance(seller.address);
    // Allow small gas variance
    expect(sellerFinalBalance - sellerInitialBalance).to.be.gte(depositAmount - 1000000n);
    expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
  });

  it("Should prevent finalize before approval", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    // Only 1 approval
    await escrow.connect(buyer).approveRelease();
    await expect(escrow.finalizeRelease()).to.be.revertedWith("Escrow not approved for release");
  });

  it("Should prevent re-finalize", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();
    await escrow.finalizeRelease();

    await expect(escrow.finalizeRelease()).to.be.revertedWith("No funds to release");
  });

  // ------------------ b) Test fallback (receive) ------------------
  it("Should accept ETH via receive() only from buyer before deposit", async function () {
    await expect(
      buyer.sendTransaction({ to: escrow, value: depositAmount })
    ).to.emit(escrow, "FundsDeposited");

    expect(await ethers.provider.getBalance(escrow)).to.equal(depositAmount);
  });

  it("Should reject receive() after deposit", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await expect(
      buyer.sendTransaction({ to: escrow, value: depositAmount })
    ).to.be.revertedWith("Only buyer can deposit via deposit()");
  });
});