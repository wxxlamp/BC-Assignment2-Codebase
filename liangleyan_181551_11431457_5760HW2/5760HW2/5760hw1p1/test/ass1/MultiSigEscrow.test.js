const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSigEscrow", function () {
  let escrow, buyer, seller, mediator, outsider;

  beforeEach(async () => {
    [buyer, seller, mediator, outsider] = await ethers.getSigners();
    const E = await ethers.getContractFactory("MultiSigEscrow");
    escrow = await E.deploy(buyer.address, seller.address, mediator.address);
    await escrow.waitForDeployment();
  });

  it("buyer deposits once", async () => {
    await expect(
      escrow.connect(buyer).deposit({ value: ethers.parseEther("1") })
    )
      .to.emit(escrow, "Deposited")
      .withArgs(buyer.address, ethers.parseEther("1"));

    expect(await escrow.escrowAmount()).to.equal(ethers.parseEther("1"));

    await expect(
      escrow.connect(buyer).deposit({ value: 1 })
    ).to.be.revertedWith("Already deposited");
  });

  it("only buyer can deposit", async () => {
    await expect(
      escrow.connect(seller).deposit({ value: 1 })
    ).to.be.revertedWith("Only buyer");
  });

  it("participants can approve once; outsider cannot", async () => {
    await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });

    await expect(escrow.connect(outsider).approveRelease())
      .to.be.revertedWith("Not a participant");

    await expect(escrow.connect(buyer).approveRelease())
      .to.emit(escrow, "Approved")
      .withArgs(buyer.address);

    await expect(escrow.connect(buyer).approveRelease())
      .to.be.revertedWith("Already approved");
  });

  it("finalizeRelease needs >=2 approvals and transfers to seller", async () => {
    const amount = ethers.parseEther("1");
    await escrow.connect(buyer).deposit({ value: amount });

    await escrow.connect(buyer).approveRelease();
    await expect(escrow.finalizeRelease())
      .to.be.revertedWith("Need >= 2 approvals");

    await escrow.connect(mediator).approveRelease();

    const sellerBefore = await ethers.provider.getBalance(seller.address);
    const tx = await escrow.finalizeRelease();
    await tx.wait();

    const sellerAfter = await ethers.provider.getBalance(seller.address);
    expect(sellerAfter).to.be.gt(sellerBefore);
    expect(await escrow.released()).to.equal(true);
  });

  it("getEscrowStatus reflects state", async () => {
    expect(await escrow.getEscrowStatus()).to.equal("Pending");

    await escrow.connect(buyer).deposit({ value: 1 });
    await escrow.connect(buyer).approveRelease();
    expect(await escrow.getEscrowStatus()).to.equal("Pending");

    await escrow.connect(seller).approveRelease();
    expect(await escrow.getEscrowStatus()).to.equal("Approved");

    await escrow.finalizeRelease();
    expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
  });
});
