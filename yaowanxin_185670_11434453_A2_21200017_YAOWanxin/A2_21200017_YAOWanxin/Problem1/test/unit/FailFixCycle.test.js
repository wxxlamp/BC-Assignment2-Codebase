const { expect } = require("chai");
const { ethers } = require("hardhat");

// Test for the supply integrity bug I found in EnergyCreditTrading
// The bug: buyCredits() was creating credits without checking marketplace supply
describe("FAIL-FIX CYCLE: EnergyCreditTrading Supply Bug", function () {
  let energyCreditTrading;
  let admin, producer, buyer;
  const INITIAL_PRICE = ethers.parseEther("0.01");

  beforeEach(async function () {
    [admin, producer, buyer] = await ethers.getSigners();

    const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
    energyCreditTrading = await EnergyCreditTrading.deploy(INITIAL_PRICE);

    await energyCreditTrading.connect(admin).registerProducer(producer.address);
    await energyCreditTrading.connect(producer).mintCredits(100);
    await energyCreditTrading.connect(producer).listCreditsForSale(100);
  });

  describe("Supply integrity tests", function () {
    it("should prevent buying more credits than available", async function () {
      const initialSupply = await energyCreditTrading.totalSupply();
      expect(initialSupply).to.equal(100);

      // Try to buy 150 credits when only 100 exist
      const purchaseAmount = 150;
      const totalCost = INITIAL_PRICE * BigInt(purchaseAmount);

      // This should fail
      await expect(
        energyCreditTrading.connect(buyer).buyCredits(purchaseAmount, { value: totalCost })
      ).to.be.revertedWith("Insufficient credits available in marketplace");

      const finalSupply = await energyCreditTrading.totalSupply();
      expect(finalSupply).to.equal(100);
      
      const buyerBalance = await energyCreditTrading.creditBalances(buyer.address);
      expect(buyerBalance).to.equal(0);
    });

    it("supply should stay constant when buying credits", async function () {
      const mintedAmount = 100;
      const initialSupply = await energyCreditTrading.totalSupply();
      expect(initialSupply).to.equal(mintedAmount);

      // Buy 50 credits
      const purchaseAmount = 50;
      const totalCost = INITIAL_PRICE * BigInt(purchaseAmount);
      await energyCreditTrading.connect(buyer).buyCredits(purchaseAmount, { value: totalCost });

      // Total supply shouldn't change - credits are just transferred
      const finalSupply = await energyCreditTrading.totalSupply();
      expect(finalSupply).to.equal(mintedAmount);
      
      const marketplacePool = await energyCreditTrading.marketplacePool();
      expect(marketplacePool).to.equal(50);
      
      const buyerBalance = await energyCreditTrading.creditBalances(buyer.address);
      expect(buyerBalance).to.equal(purchaseAmount);
      
      const totalSold = await energyCreditTrading.totalSold();
      expect(totalSold).to.equal(purchaseAmount);
    });
  });
});
