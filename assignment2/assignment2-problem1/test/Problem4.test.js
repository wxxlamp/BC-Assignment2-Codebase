const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Escrow", function () {
  let Escrow, escrow;
  let buyer, seller, mediator, other;
  const depositAmount = ethers.parseEther("1");

  beforeEach(async function () {
    [buyer, seller, mediator, other] = await ethers.getSigners();
    Escrow = await ethers.getContractFactory("Escrow");
    escrow = await Escrow.deploy(buyer.address, seller.address, mediator.address);
 
  });

  it("should initialize parties correctly", async function () {
    expect(await escrow.buyer()).to.equal(buyer.address);
    expect(await escrow.seller()).to.equal(seller.address);
    expect(await escrow.mediator()).to.equal(mediator.address);
    expect(await escrow.fundsReleased()).to.equal(false);
  });

  it("buyer can deposit funds", async function () {
    await expect(escrow.connect(buyer).deposit({ value: depositAmount }))
      .to.emit(escrow, "Deposited")
      .withArgs(buyer.address, depositAmount);

    expect(await escrow.depositedAmount()).to.equal(depositAmount);
  });

  it("should revert if non-buyer tries to deposit", async function () {
    await expect(
      escrow.connect(seller).deposit({ value: depositAmount })
    ).to.be.revertedWith("Only buyer can deposit");

    await expect(
      escrow.connect(mediator).deposit({ value: depositAmount })
    ).to.be.revertedWith("Only buyer can deposit");
  });

  it("should revert if deposit amount is zero", async function () {
    await expect(
      escrow.connect(buyer).deposit({ value: 0 })
    ).to.be.revertedWith("Must deposit > 0");
  });

  it("parties can approve release", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });

    await expect(escrow.connect(buyer).approveRelease())
      .to.emit(escrow, "Approval")
      .withArgs(buyer.address);

    await expect(escrow.connect(seller).approveRelease())
      .to.emit(escrow, "Approval")
      .withArgs(seller.address);

    expect(await escrow.approvalCount()).to.equal(2);
    expect(await escrow.approved(buyer.address)).to.equal(true);
    expect(await escrow.approved(seller.address)).to.equal(true);
  });

  it("should revert if party approves twice", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await escrow.connect(buyer).approveRelease();

    await expect(
      escrow.connect(buyer).approveRelease()
    ).to.be.revertedWith("Already approved");
  });

  it("should revert if non-party tries to approve", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });

    await expect(
      escrow.connect(other).approveRelease()
    ).to.be.revertedWith("Not a party");
  });

  it("should finalize release when 2 approvals reached", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });

    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    
    await expect(() => escrow.finalizeRelease())
      .to.changeEtherBalances(
        [seller, escrow], 
        [depositAmount, -depositAmount]
      );

    expect(await escrow.fundsReleased()).to.equal(true);
    expect(await escrow.depositedAmount()).to.equal(0);
  });

  it("should revert finalize if less than 2 approvals", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await escrow.connect(buyer).approveRelease();

    await expect(
      escrow.finalizeRelease()
    ).to.be.revertedWith("Not enough approvals");
  });

  it("should revert finalize if already released", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });

    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    await escrow.finalizeRelease();

    await expect(
      escrow.finalizeRelease()
    ).to.be.revertedWith("Already finalized");
  });

  it("getEscrowStatus should return correct status", async function () {
    expect(await escrow.getEscrowStatus()).to.equal("Pending");

    await escrow.connect(buyer).deposit({ value: depositAmount });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    expect(await escrow.getEscrowStatus()).to.equal("Approved");

    await escrow.finalizeRelease();

    expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
  });
});