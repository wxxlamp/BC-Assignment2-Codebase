const {
  loadFixture,
} = require("@nomicfoundation/hardhat-toolbox/network-helpers");
const { anyValue } = require("@nomicfoundation/hardhat-chai-matchers/withArgs");
const { expect } = require("chai");

describe("EnergyCreditMarket - Q2", function () {
  async function deployMarketFixture() {
    const [admin, producer, buyer, other] = await ethers.getSigners();

    const initialPrice = 1_000n; // 1000 wei / credit

    const Market = await ethers.getContractFactory("EnergyCreditMarket");
    const market = await Market.deploy(initialPrice);

    return { market, admin, producer, buyer, other, initialPrice };
  }

  // ------------------------------------------------------------------------
  // Deployment
  // ------------------------------------------------------------------------
  describe("Deployment", function () {
    it("should set admin and initial price correctly", async function () {
      const { market, admin, initialPrice } = await loadFixture(
        deployMarketFixture
      );

      expect(await market.admin()).to.equal(admin.address);
      expect(await market.unitPrice()).to.equal(initialPrice);
    });

    it("should revert if initial price is zero", async function () {
      const Market = await ethers.getContractFactory("EnergyCreditMarket");
      await expect(Market.deploy(0)).to.be.revertedWith("Price must be > 0");
    });
  });

  // ------------------------------------------------------------------------
  // Role Management: registerProducer
  // ------------------------------------------------------------------------
  describe("Producer registration", function () {
    it("should allow only admin to register producer", async function () {
      const { market, producer, other } = await loadFixture(
        deployMarketFixture
      );

      await expect(
        market.connect(other).registerProducer(producer.address)
      ).to.be.revertedWith("Only admin");

      await expect(market.registerProducer(producer.address))
        .to.emit(market, "ProducerRegistered")
        .withArgs(producer.address);

      expect(await market.isProducer(producer.address)).to.equal(true);
    });

    it("should reject zero address as producer", async function () {
      const { market } = await loadFixture(deployMarketFixture);

      await expect(
        market.registerProducer(ethers.ZeroAddress)
      ).to.be.revertedWith("Zero address");
    });

    it("should reject duplicate producer registration", async function () {
      const { market, producer } = await loadFixture(deployMarketFixture);

      await market.registerProducer(producer.address);
      await expect(
        market.registerProducer(producer.address)
      ).to.be.revertedWith("Already producer");
    });
  });

  // ------------------------------------------------------------------------
  // Minting
  // ------------------------------------------------------------------------
  describe("Minting credits", function () {
    it("should reject minting by non-producer", async function () {
      const { market } = await loadFixture(deployMarketFixture);

      await expect(market.mintCredits(10n)).to.be.revertedWith(
        "Not a producer"
      );
    });

    it("should reject zero amount", async function () {
      const { market, producer } = await loadFixture(deployMarketFixture);

      await market.registerProducer(producer.address);

      await expect(
        market.connect(producer).mintCredits(0n)
      ).to.be.revertedWith("Amount must be > 0");
    });

    it("should mint credits to contract inventory and update totals", async function () {
      const { market, producer } = await loadFixture(deployMarketFixture);

      await market.registerProducer(producer.address);

      const amount = 50n;

      await expect(market.connect(producer).mintCredits(amount))
        .to.emit(market, "CreditsMinted")
        .withArgs(producer.address, amount);

      const inventory = await market.getInventory(await market.getAddress());
      expect(inventory).to.equal(amount);

      expect(await market.totalSupply()).to.equal(amount);
      expect(await market.totalIssued()).to.equal(amount);
    });
  });

  // ------------------------------------------------------------------------
  // Buying credits
  // ------------------------------------------------------------------------
  describe("Buying credits", function () {
    async function deployWithInventoryFixture() {
      const base = await deployMarketFixture();
      const { market, producer } = base;

      await market.registerProducer(producer.address);
      await market.connect(producer).mintCredits(100n);

      return base;
    }

    it("should reject zero amount", async function () {
      const { market } = await loadFixture(deployWithInventoryFixture);

      await expect(market.buyCredits(0n)).to.be.revertedWith(
        "Amount must be > 0"
      );
    });

    it("should reject incorrect payment", async function () {
      const { market, initialPrice } = await loadFixture(
        deployWithInventoryFixture
      );

      const amount = 10n;
      const correctCost = amount * initialPrice;

      await expect(
        market.buyCredits(amount, { value: correctCost - 1n })
      ).to.be.revertedWith("Incorrect payment");

      await expect(
        market.buyCredits(amount, { value: correctCost + 1n })
      ).to.be.revertedWith("Incorrect payment");
    });

    it("should reject when inventory insufficient", async function () {
      const { market, initialPrice } = await loadFixture(
        deployWithInventoryFixture
      );

      const amount = 200n; // > 100 minted
      const cost = amount * initialPrice;

      await expect(
        market.buyCredits(amount, { value: cost })
      ).to.be.revertedWith("Insufficient market inventory");
    });

    it("should transfer credits to buyer and update totals", async function () {
      const { market, buyer, initialPrice } = await loadFixture(
        deployWithInventoryFixture
      );

      const amount = 20n;
      const cost = amount * initialPrice;

      await expect(
        market.connect(buyer).buyCredits(amount, { value: cost })
      )
        .to.emit(market, "CreditsPurchased")
        .withArgs(buyer.address, amount, cost);

      const marketInventory = await market.getInventory(
        await market.getAddress()
      );
      const buyerBalance = await market.getInventory(buyer.address);

      expect(marketInventory).to.equal(100n - amount);
      expect(buyerBalance).to.equal(amount);
      expect(await market.totalSold()).to.equal(amount);
    });
  });

  // ------------------------------------------------------------------------
  // Transfer & Redemption
  // ------------------------------------------------------------------------
  describe("Transfer & Redemption", function () {
    async function deployWithBuyerBalanceFixture() {
      const base = await deployMarketFixture();
      const { market, producer, buyer, initialPrice } = base;

      await market.registerProducer(producer.address);
      await market.connect(producer).mintCredits(100n);

      const amountToBuy = 40n;
      const cost = amountToBuy * initialPrice;
      await market.connect(buyer).buyCredits(amountToBuy, { value: cost });

      return base;
    }

    // --- transferCredits ---

    it("should reject transfer to zero address", async function () {
      const { market, buyer } = await loadFixture(
        deployWithBuyerBalanceFixture
      );

      await expect(
        market.connect(buyer).transferCredits(ethers.ZeroAddress, 10n)
      ).to.be.revertedWith("Zero address");
    });

    it("should reject zero transfer amount", async function () {
      const { market, buyer } = await loadFixture(
        deployWithBuyerBalanceFixture
      );

      await expect(
        market.connect(buyer).transferCredits(
          "0x0000000000000000000000000000000000000001",
          0n
        )
      ).to.be.revertedWith("Amount must be > 0");
    });

    it("should reject transfer when balance insufficient", async function () {
      const { market, other } = await loadFixture(deployMarketFixture);

      await expect(
        market
          .connect(other)
          .transferCredits(
            "0x0000000000000000000000000000000000000001",
            1n
          )
      ).to.be.revertedWith("Insufficient balance");
    });

    it("should transfer credits between accounts", async function () {
      const { market, buyer, other } = await loadFixture(
        deployWithBuyerBalanceFixture
      );

      const amount = 15n;

      await expect(
        market.connect(buyer).transferCredits(other.address, amount)
      )
        .to.emit(market, "CreditsTransferred")
        .withArgs(buyer.address, other.address, amount);

      const buyerBalance = await market.getInventory(buyer.address);
      const otherBalance = await market.getInventory(other.address);

      expect(buyerBalance).to.equal(40n - amount);
      expect(otherBalance).to.equal(amount);
    });

    // --- redeemCredits ---

    it("should reject redeem zero amount", async function () {
      const { market, buyer } = await loadFixture(
        deployWithBuyerBalanceFixture
      );

      await expect(
        market.connect(buyer).redeemCredits(0n)
      ).to.be.revertedWith("Amount must be > 0");
    });

    it("should reject redeem when balance insufficient", async function () {
      const { market, other } = await loadFixture(deployMarketFixture);

      await expect(
        market.connect(other).redeemCredits(1n)
      ).to.be.revertedWith("Insufficient balance");
    });

    it("should burn credits and update supply and redeemed totals", async function () {
      const { market, buyer } = await loadFixture(
        deployWithBuyerBalanceFixture
      );

      const beforeSupply = await market.totalSupply();
      const beforeRedeemed = await market.totalRedeemed();

      const amount = 10n;

      await expect(market.connect(buyer).redeemCredits(amount))
        .to.emit(market, "CreditsRedeemed")
        .withArgs(buyer.address, amount);

      const buyerBalance = await market.getInventory(buyer.address);
      expect(buyerBalance).to.equal(40n - amount);

      const afterSupply = await market.totalSupply();
      const afterRedeemed = await market.totalRedeemed();

      expect(afterSupply).to.equal(beforeSupply - amount);
      expect(afterRedeemed).to.equal(beforeRedeemed + amount);
    });
  });

  // ------------------------------------------------------------------------
  // Views & Market Summary
  // ------------------------------------------------------------------------
  describe("View functions", function () {
    it("should return correct inventory for any address", async function () {
      const { market, buyer } = await loadFixture(deployMarketFixture);

      expect(await market.getInventory(buyer.address)).to.equal(0n);
    });

    it("should return correct market summary", async function () {
      const { market, producer, initialPrice } = await loadFixture(
        deployMarketFixture
      );

      await market.registerProducer(producer.address);
      await market.connect(producer).mintCredits(30n);
      await market.connect(producer).mintCredits(10n);

      const [price, supply, redeemed] = await market.getMarketSummary();

      expect(price).to.equal(initialPrice);
      expect(supply).to.equal(40n);
      expect(redeemed).to.equal(0n);
    });

    it("should return detailed metrics", async function () {
      const { market, producer, buyer, initialPrice } = await loadFixture(
        deployMarketFixture
      );

      await market.registerProducer(producer.address);
      await market.connect(producer).mintCredits(100n);

      const cost = 20n * initialPrice;
      await market.connect(buyer).buyCredits(20n, { value: cost });

      await market.connect(buyer).redeemCredits(5n);

      const [issued, sold, redeemed] = await market.getDetailedMetrics();

      expect(issued).to.equal(100n);
      expect(sold).to.equal(20n);
      expect(redeemed).to.equal(5n);
    });
  });

  // ------------------------------------------------------------------------
  // Dynamic pricing
  // ------------------------------------------------------------------------
  describe("Dynamic pricing", function () {
    it("should allow only admin to change unit price", async function () {
      const { market, other } = await loadFixture(deployMarketFixture);

      await expect(
        market.connect(other).setUnitPrice(2_000n)
      ).to.be.revertedWith("Only admin");
    });

    it("should reject zero price", async function () {
      const { market } = await loadFixture(deployMarketFixture);

      await expect(market.setUnitPrice(0n)).to.be.revertedWith(
        "Price must be > 0"
      );
    });

    it("should update unit price and emit event", async function () {
      const { market, initialPrice } = await loadFixture(
        deployMarketFixture
      );

      const newPrice = 2_000n;

      await expect(market.setUnitPrice(newPrice))
        .to.emit(market, "PriceUpdated")
        .withArgs(initialPrice, newPrice);

      expect(await market.unitPrice()).to.equal(newPrice);
    });
  });
});
