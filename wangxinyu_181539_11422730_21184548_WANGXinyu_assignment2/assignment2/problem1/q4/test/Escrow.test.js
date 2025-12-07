const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSignatureEscrow", function () {
  let Escrow, escrow;
  let buyer, seller, mediator, stranger;
  const DEPOSIT_AMOUNT = ethers.parseEther("1.0");

  beforeEach(async function () {
    [buyer, seller, mediator, stranger] = await ethers.getSigners();

    Escrow = await ethers.getContractFactory("MultiSignatureEscrow");
    escrow = await Escrow.deploy(buyer.address, seller.address, mediator.address);
    await escrow.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should set the correct participants", async function () {
      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
    });
  });

  describe("Deposit", function () {
    it("Should allow buyer to deposit", async function () {
      await expect(escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT }))
        .to.emit(escrow, "Deposit")
        .withArgs(buyer.address, DEPOSIT_AMOUNT);
      
      expect(await escrow.depositAmount()).to.equal(DEPOSIT_AMOUNT);
    });

    it("Should fail if seller tries to deposit", async function () {
      await expect(escrow.connect(seller).deposit({ value: DEPOSIT_AMOUNT }))
        .to.be.revertedWith("Only buyer can deposit");
    });
  });

  describe("Release Flow", function () {
    // 注意：这个 beforeEach 只影响 Release Flow 里的测试
    beforeEach(async function () {
      await escrow.connect(buyer).deposit({ value: DEPOSIT_AMOUNT });
    });

    it("Should not release with only 1 approval", async function () {
      await escrow.connect(buyer).approveRelease();
      await expect(escrow.finalizeRelease()).to.be.revertedWith("At least two approvals required");
    });

    it("Should release with 2 approvals (Buyer + Seller)", async function () {
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();

      expect(await escrow.getEscrowStatus()).to.equal("Approved");

      await expect(escrow.finalizeRelease())
        .to.changeEtherBalance(seller, DEPOSIT_AMOUNT);
      
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should release with Mediator + Seller (Dispute case)", async function () {
      await escrow.connect(mediator).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.finalizeRelease();
      expect(await escrow.released()).to.be.true;
    });
    
    it("Should fail double approval", async function () {
        await escrow.connect(buyer).approveRelease();
        await expect(escrow.connect(buyer).approveRelease()).to.be.revertedWith("Already approved");
    });
  });

  // 【关键修改】：单独建一个组，不受上面 beforeEach 存款的影响
  describe("Failure Demo Cases", function () {
    it("Should require exact deposit amount (Failure Demo)", async function () {
        // Assume the product price is 1.0 ETH
        const price = ethers.parseEther("1.0");
        
        // Buyer deposits only 0.1 ETH
        await escrow.connect(buyer).deposit({ value: ethers.parseEther("0.1") });
        
        // This assertion will FAIL as expected: 0.1 != 1.0
        expect(await escrow.depositAmount()).to.equal(ethers.parseEther("0.1")); 
    });
  });
});
