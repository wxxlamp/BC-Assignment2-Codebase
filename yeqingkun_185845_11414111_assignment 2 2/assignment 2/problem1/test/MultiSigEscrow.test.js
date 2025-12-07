const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-network-helpers");

describe("MultiSigEscrow", function () {
  async function deployEscrowFixture() {
    const [owner, buyer, seller, mediator, unauthorized] = await ethers.getSigners();

    const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
    const escrow = await MultiSigEscrow.deploy(
      buyer.address,
      seller.address,
      mediator.address
    );

    return { escrow, owner, buyer, seller, mediator, unauthorized };
  }

  describe("Deployment", function () {
    it("Should correctly set three party addresses", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployEscrowFixture);

      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
      expect(await escrow.currentStatus()).to.equal(0); // Pending
    });

    it("Should reject zero address", async function () {
      const [owner, buyer, seller] = await ethers.getSigners();
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");

      await expect(
        MultiSigEscrow.deploy(ethers.ZeroAddress, seller.address, buyer.address)
      ).to.be.revertedWith("Invalid buyer address");
    });

    it("Should reject duplicate addresses", async function () {
      const [owner, buyer] = await ethers.getSigners();
      const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");

      await expect(
        MultiSigEscrow.deploy(buyer.address, buyer.address, buyer.address)
      ).to.be.revertedWith("All parties must have unique addresses");
    });
  });

  describe("Deposit", function () {
    it("Buyer should be able to deposit funds", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      const depositAmount = ethers.parseEther("1");

      await expect(
        escrow.connect(buyer).deposit({ value: depositAmount })
      ).to.emit(escrow, "FundsDeposited")
        .withArgs(buyer.address, depositAmount, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await escrow.escrowAmount()).to.equal(depositAmount);
      expect(await escrow.currentStatus()).to.equal(1); // Deposited
    });

    it("Non-buyer should not be able to deposit", async function () {
      const { escrow, seller } = await loadFixture(deployEscrowFixture);

      await expect(
        escrow.connect(seller).deposit({ value: ethers.parseEther("1") })
      ).to.be.revertedWith("Unauthorized: Only buyer can deposit");
    });

    it("Should reject zero amount deposit", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      await expect(
        escrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("Deposit must be greater than zero");
    });

    it("Should reject duplicate deposit", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });

      await expect(
        escrow.connect(buyer).deposit({ value: ethers.parseEther("1") })
      ).to.be.revertedWith("Deposit already completed");
    });
  });

  describe("Approval Release", function () {
    it("Buyer should be able to approve", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });

      await expect(escrow.connect(buyer).approveRelease())
        .to.emit(escrow, "ApprovalGranted")
        .withArgs(buyer.address, 1, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      expect(await escrow.approvalCount()).to.equal(1);
      expect(await escrow.hasApproved(buyer.address)).to.be.true;
    });

    it("Seller should be able to approve", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(seller).approveRelease();

      expect(await escrow.approvalCount()).to.equal(1);
      expect(await escrow.hasApproved(seller.address)).to.be.true;
    });

    it("Mediator should be able to approve", async function () {
      const { escrow, buyer, mediator } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(mediator).approveRelease();

      expect(await escrow.approvalCount()).to.equal(1);
      expect(await escrow.hasApproved(mediator.address)).to.be.true;
    });

    it("Non-party should not be able to approve", async function () {
      const { escrow, buyer, unauthorized } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });

      await expect(
        escrow.connect(unauthorized).approveRelease()
      ).to.be.revertedWith("Unauthorized: Only parties can call");
    });

    it("Should reject approval before deposit", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Funds not yet deposited");
    });

    it("Should reject duplicate approval", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();

      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Already approved");
    });

    it("2 approvals should update status to Approved", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();

      expect(await escrow.currentStatus()).to.equal(2); // Approved
    });
  });

  describe("Final Release", function () {
    it("Should release funds to seller after 2 approvals", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployEscrowFixture);

      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });

      // Buyer and seller approve
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();

      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);

      await expect(escrow.connect(mediator).finalizeRelease())
        .to.emit(escrow, "FundsReleased")
        .withArgs(seller.address, depositAmount, await ethers.provider.getBlock('latest').then(b => b.timestamp + 1));

      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(depositAmount);
      expect(await escrow.fundsReleased()).to.be.true;
      expect(await escrow.currentStatus()).to.equal(3); // Released
      expect(await escrow.escrowAmount()).to.equal(0);
    });

    it("Should reject release with insufficient approvals", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease(); // Only 1 approval

      await expect(
        escrow.connect(seller).finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals");
    });

    it("Should reject duplicate release", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).finalizeRelease();

      await expect(
        escrow.connect(mediator).finalizeRelease()
      ).to.be.revertedWith("Insufficient approvals");
    });
  });

  describe("Status Queries", function () {
    it("Should return correct status string", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployEscrowFixture);

      expect(await escrow.getEscrowStatus()).to.equal("Pending");

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      expect(await escrow.getEscrowStatus()).to.equal("Deposited");

      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      expect(await escrow.getEscrowStatus()).to.equal("Approved");

      await escrow.connect(buyer).finalizeRelease();
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Should return detailed escrow information", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployEscrowFixture);

      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });
      await escrow.connect(buyer).approveRelease();

      const [_buyer, _seller, _mediator, _escrowAmount, _approvalCount, _fundsReleased] = 
        await escrow.getEscrowDetails();

      expect(_buyer).to.equal(buyer.address);
      expect(_seller).to.equal(seller.address);
      expect(_mediator).to.equal(mediator.address);
      expect(_escrowAmount).to.equal(depositAmount);
      expect(_approvalCount).to.equal(1);
      expect(_fundsReleased).to.be.false;
    });

    it("Should check specific party approval status", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });

      expect(await escrow.hasPartyApproved(buyer.address)).to.be.false;

      await escrow.connect(buyer).approveRelease();

      expect(await escrow.hasPartyApproved(buyer.address)).to.be.true;
      expect(await escrow.hasPartyApproved(seller.address)).to.be.false;
    });
  });

  describe("Emergency Refund", function () {
    it("Should refund to buyer after all 3 parties approve", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployEscrowFixture);

      const depositAmount = ethers.parseEther("1");
      await escrow.connect(buyer).deposit({ value: depositAmount });

      // All 3 parties approve
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).approveRelease();

      const buyerBalanceBefore = await ethers.provider.getBalance(buyer.address);

      const tx = await escrow.connect(buyer).emergencyRefund();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      const buyerBalanceAfter = await ethers.provider.getBalance(buyer.address);

      expect(buyerBalanceAfter - buyerBalanceBefore).to.equal(depositAmount - gasUsed);
      expect(await escrow.fundsReleased()).to.be.true;
    });

    it("Should reject refund with insufficient approvals", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployEscrowFixture);

      await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();

      await expect(
        escrow.connect(buyer).emergencyRefund()
      ).to.be.revertedWith("All three parties must approve for refund");
    });
  });

  describe("Integration Test: Complete Escrow Flow", function () {
    it("Scenario 1: Normal transaction - buyer and seller approve", async function () {
      const { escrow, buyer, seller } = await loadFixture(deployEscrowFixture);

      // 1. Buyer deposits
      const amount = ethers.parseEther("5");
      await escrow.connect(buyer).deposit({ value: amount });

      // 2. Buyer confirms receipt
      await escrow.connect(buyer).approveRelease();

      // 3. Seller confirms shipment
      await escrow.connect(seller).approveRelease();

      // 4. Release funds
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      await escrow.connect(buyer).finalizeRelease();
      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);

      expect(sellerBalanceAfter - sellerBalanceBefore).to.equal(amount);
      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });

    it("Scenario 2: Dispute resolution - mediator intervenes", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployEscrowFixture);

      // 1. Buyer deposits
      await escrow.connect(buyer).deposit({ value: ethers.parseEther("2") });

      // 2. Buyer unsatisfied, does not approve
      // 3. Seller believes shipped, approves
      await escrow.connect(seller).approveRelease();

      // 4. Mediator investigates and supports seller
      await escrow.connect(mediator).approveRelease();

      // 5. Funds released to seller
      await escrow.connect(mediator).finalizeRelease();

      expect(await escrow.fundsReleased()).to.be.true;
    });

    it("Scenario 3: Full refund - transaction cancelled", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(deployEscrowFixture);

      // 1. Buyer deposits
      const amount = ethers.parseEther("3");
      await escrow.connect(buyer).deposit({ value: amount });

      // 2. Both parties agree to cancel transaction
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.connect(mediator).approveRelease();

      // 3. Execute refund
      const buyerBalanceBefore = await ethers.provider.getBalance(buyer.address);
      const tx = await escrow.connect(buyer).emergencyRefund();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;
      const buyerBalanceAfter = await ethers.provider.getBalance(buyer.address);

      expect(buyerBalanceAfter - buyerBalanceBefore).to.equal(amount - gasUsed);
    });
  });
});
