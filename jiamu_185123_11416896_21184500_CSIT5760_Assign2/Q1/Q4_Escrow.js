const {
  loadFixture,
} = require("@nomicfoundation/hardhat-toolbox/network-helpers");
const { expect } = require("chai");

describe("MultiSigEscrow - Q4", function () {
  async function deployEscrowFixture() {
    const [buyer, seller, mediator, other] = await ethers.getSigners();

    const Escrow = await ethers.getContractFactory("MultiSigEscrow");
    const escrow = await Escrow.deploy(
      buyer.address,
      seller.address,
      mediator.address
    );

    return { escrow, buyer, seller, mediator, other };
  }

  async function deployFundedEscrowFixture() {
    const base = await deployEscrowFixture();
    const { escrow, buyer } = base;

    const value = ethers.parseEther("1");

    await expect(
      escrow.connect(buyer).deposit({ value })
    ).to.emit(escrow, "Deposited");

    return { ...base, value };
  }

  // ------------------------------------------------------------------------
  // Deployment
  // ------------------------------------------------------------------------
  describe("Deployment", function () {
    it("should set participants correctly", async function () {
      const { escrow, buyer, seller, mediator } = await loadFixture(
        deployEscrowFixture
      );

      expect(await escrow.buyer()).to.equal(buyer.address);
      expect(await escrow.seller()).to.equal(seller.address);
      expect(await escrow.mediator()).to.equal(mediator.address);
    });

    it("should revert if any participant is zero address", async function () {
      const [buyer, seller, mediator] = await ethers.getSigners();
      const Escrow = await ethers.getContractFactory("MultiSigEscrow");

      await expect(
        Escrow.deploy(ethers.ZeroAddress, seller.address, mediator.address)
      ).to.be.revertedWith("Buyer is zero address");

      await expect(
        Escrow.deploy(buyer.address, ethers.ZeroAddress, mediator.address)
      ).to.be.revertedWith("Seller is zero address");

      await expect(
        Escrow.deploy(buyer.address, seller.address, ethers.ZeroAddress)
      ).to.be.revertedWith("Mediator is zero address");
    });

    it("should revert if roles are not distinct", async function () {
      const [buyer, seller, mediator] = await ethers.getSigners();
      const Escrow = await ethers.getContractFactory("MultiSigEscrow");

      // buyer == seller
      await expect(
        Escrow.deploy(buyer.address, buyer.address, mediator.address)
      ).to.be.revertedWith("Roles must be distinct");

      // buyer == mediator
      await expect(
        Escrow.deploy(buyer.address, seller.address, buyer.address)
      ).to.be.revertedWith("Roles must be distinct");

      // seller == mediator
      await expect(
        Escrow.deploy(buyer.address, seller.address, seller.address)
      ).to.be.revertedWith("Roles must be distinct");
    });
  });

  // ------------------------------------------------------------------------
  // deposit
  // ------------------------------------------------------------------------
  describe("Deposit", function () {
    it("should allow only buyer to deposit", async function () {
      const { escrow, seller, mediator, other } = await loadFixture(
        deployEscrowFixture
      );

      const value = ethers.parseEther("0.5");

      await expect(
        escrow.connect(seller).deposit({ value })
      ).to.be.revertedWith("Only buyer can deposit");

      await expect(
        escrow.connect(mediator).deposit({ value })
      ).to.be.revertedWith("Only buyer can deposit");

      await expect(
        escrow.connect(other).deposit({ value })
      ).to.be.revertedWith("Only buyer can deposit");
    });

    it("should reject zero ether", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      await expect(
        escrow.connect(buyer).deposit({ value: 0 })
      ).to.be.revertedWith("No Ether sent");
    });

    it("should reject deposit if already funded", async function () {
      const { escrow, buyer } = await loadFixture(deployFundedEscrowFixture);

      const value = ethers.parseEther("0.1");

      await expect(
        escrow.connect(buyer).deposit({ value })
      ).to.be.revertedWith("Already funded");
    });

    it("should set state correctly and emit event on first deposit", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      const value = ethers.parseEther("1");

      await expect(
        escrow.connect(buyer).deposit({ value })
      )
        .to.emit(escrow, "Deposited")
        .withArgs(buyer.address, value);

      expect(await escrow.isFunded()).to.equal(true);
      expect(await escrow.depositAmount()).to.equal(value);

      const contractBalance = await ethers.provider.getBalance(
        await escrow.getAddress()
      );
      expect(contractBalance).to.equal(value);
    });
  });

  // ------------------------------------------------------------------------
  // approveRelease
  // ------------------------------------------------------------------------
  describe("Approve release", function () {
    it("should allow only participants to approve", async function () {
      const { escrow, other } = await loadFixture(deployFundedEscrowFixture);

      await expect(
        escrow.connect(other).approveRelease()
      ).to.be.revertedWith("Not a participant");
    });

    it("should reject approve if not funded", async function () {
      const { escrow, buyer } = await loadFixture(deployEscrowFixture);

      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("No funds in escrow");
    });

    it("should reject approve if funds already released", async function () {
      const { escrow, buyer, seller, mediator } =
        await loadFixture(deployFundedEscrowFixture);

      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.finalizeRelease();

      await expect(
        escrow.connect(mediator).approveRelease()
      ).to.be.revertedWith("No funds in escrow");
    });


    it("should not allow double approval from same address", async function () {
      const { escrow, buyer } = await loadFixture(deployFundedEscrowFixture);

      await escrow.connect(buyer).approveRelease();

      await expect(
        escrow.connect(buyer).approveRelease()
      ).to.be.revertedWith("Already approved");
    });

    it("should increase approvalCount and mark hasApproved", async function () {
      const { escrow, buyer, seller, mediator } =
        await loadFixture(deployFundedEscrowFixture);

      await expect(escrow.connect(buyer).approveRelease())
        .to.emit(escrow, "ReleaseApproved")
        .withArgs(buyer.address, 1);

      expect(await escrow.approvalCount()).to.equal(1);
      expect(await escrow.hasApproved(buyer.address)).to.equal(true);

      await expect(escrow.connect(seller).approveRelease())
        .to.emit(escrow, "ReleaseApproved")
        .withArgs(seller.address, 2);

      expect(await escrow.approvalCount()).to.equal(2);
      expect(await escrow.hasApproved(seller.address)).to.equal(true);

      await escrow.connect(mediator).approveRelease();
      expect(await escrow.approvalCount()).to.equal(3);
      expect(await escrow.hasApproved(mediator.address)).to.equal(true);
    });
  });

  // ------------------------------------------------------------------------
  // finalizeRelease
  // ------------------------------------------------------------------------
  describe("Finalize release", function () {
    it("should reject if not funded", async function () {
      const { escrow } = await loadFixture(deployEscrowFixture);

      await expect(escrow.finalizeRelease()).to.be.revertedWith(
        "No funds in escrow"
      );
    });

    it("should reject if funds already released", async function () {
      const { escrow, buyer, seller } = await loadFixture(
        deployFundedEscrowFixture
      );

      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.finalizeRelease();

      await expect(escrow.finalizeRelease()).to.be.revertedWith(
        "No funds in escrow"
      );
    });

    it("should reject if approvals < 2", async function () {
      const { escrow, buyer } = await loadFixture(deployFundedEscrowFixture);

      await escrow.connect(buyer).approveRelease();

      await expect(escrow.finalizeRelease()).to.be.revertedWith(
        "Not enough approvals"
      );
    });

    it("should transfer funds to seller and update state when approvals >= 2", async function () {
      const { escrow, buyer, seller, mediator, value } =
        await loadFixture(deployFundedEscrowFixture);

      // buyer + mediator 两个同意
      await escrow.connect(buyer).approveRelease();
      await escrow.connect(mediator).approveRelease();

      const beforeSellerBalance = await ethers.provider.getBalance(
        seller.address
      );
      const beforeEscrowBalance = await ethers.provider.getBalance(
        await escrow.getAddress()
      );

      await expect(escrow.finalizeRelease())
        .to.emit(escrow, "FundsReleased")
        .withArgs(seller.address, value);

      const afterSellerBalance = await ethers.provider.getBalance(
        seller.address
      );
      const afterEscrowBalance = await ethers.provider.getBalance(
        await escrow.getAddress()
      );

      expect(await escrow.fundsReleased()).to.equal(true);
      expect(await escrow.isFunded()).to.equal(false);
      expect(await escrow.depositAmount()).to.equal(0n);

      expect(beforeEscrowBalance).to.equal(value);
      expect(afterEscrowBalance).to.equal(0n);
      expect(afterSellerBalance).to.equal(beforeSellerBalance + value);
    });
  });

  // ------------------------------------------------------------------------
  // getEscrowStatus
  // ------------------------------------------------------------------------
  describe("Escrow status view", function () {
    it("should return 'Pending' initially", async function () {
      const { escrow } = await loadFixture(deployEscrowFixture);

      expect(await escrow.getEscrowStatus()).to.equal("Pending");
    });

    it("should stay 'Pending' after deposit but fewer than 2 approvals", async function () {
      const { escrow, buyer } = await loadFixture(deployFundedEscrowFixture);

      expect(await escrow.getEscrowStatus()).to.equal("Pending");

      // 一个 approval 也还是 Pending
      await escrow.connect(buyer).approveRelease();
      expect(await escrow.getEscrowStatus()).to.equal("Pending");
    });

    it("should return 'Approved' after at least 2 approvals while funded", async function () {
      const { escrow, buyer, mediator } = await loadFixture(
        deployFundedEscrowFixture
      );

      await escrow.connect(buyer).approveRelease();
      await escrow.connect(mediator).approveRelease();

      expect(await escrow.getEscrowStatus()).to.equal("Approved");
    });

    it("should return 'Funds Released' after finalizeRelease", async function () {
      const { escrow, buyer, seller } = await loadFixture(
        deployFundedEscrowFixture
      );

      await escrow.connect(buyer).approveRelease();
      await escrow.connect(seller).approveRelease();
      await escrow.finalizeRelease();

      expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
    });
  });
});
