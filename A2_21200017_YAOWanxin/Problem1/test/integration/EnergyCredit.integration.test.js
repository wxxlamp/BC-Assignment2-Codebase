const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EnergyCreditTrading - Integration Tests", function () {
  let energyCreditTrading;
  let admin, producer1, producer2, consumer1, consumer2, consumer3;
  const INITIAL_PRICE = ethers.parseEther("0.01"); // 0.01 ETH per credit

  beforeEach(async function () {
    // Get signers
    [admin, producer1, producer2, consumer1, consumer2, consumer3] = await ethers.getSigners();

    // Deploy contract
    const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
    energyCreditTrading = await EnergyCreditTrading.deploy(INITIAL_PRICE);
  });

  describe("End-to-End Credit Lifecycle", function () {
    it("should handle complete credit lifecycle: registration → minting → purchasing → transfer → redemption", async function () {
      // Step 1: Producer Registration
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      expect(await energyCreditTrading.registeredProducers(producer1.address)).to.be.true;

      // Step 2: Minting Credits
      const mintAmount = 1000;
      await energyCreditTrading.connect(producer1).mintCredits(mintAmount);
      
      expect(await energyCreditTrading.creditBalances(producer1.address)).to.equal(mintAmount);
      expect(await energyCreditTrading.totalSupply()).to.equal(mintAmount);

      // Step 2.5: List credits for sale in marketplace
      await energyCreditTrading.connect(producer1).listCreditsForSale(mintAmount);
      expect(await energyCreditTrading.marketplacePool()).to.equal(mintAmount);
      expect(await energyCreditTrading.creditBalances(producer1.address)).to.equal(0);

      // Step 3: Purchasing Credits
      const purchaseAmount = 300;
      const purchaseCost = INITIAL_PRICE * BigInt(purchaseAmount);
      
      await energyCreditTrading.connect(consumer1).buyCredits(purchaseAmount, { value: purchaseCost });
      
      expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(purchaseAmount);
      expect(await energyCreditTrading.totalSold()).to.equal(purchaseAmount);
      
      // Verify contract received payment
      expect(await ethers.provider.getBalance(energyCreditTrading.target)).to.equal(purchaseCost);

      // Step 4: Transfer Credits
      const transferAmount = 100;
      await energyCreditTrading.connect(consumer1).transferCredits(consumer2.address, transferAmount);
      
      expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(200);
      expect(await energyCreditTrading.creditBalances(consumer2.address)).to.equal(100);

      // Step 5: Redemption
      const redeemAmount = 50;
      await energyCreditTrading.connect(consumer2).redeemCredits(redeemAmount);
      
      expect(await energyCreditTrading.creditBalances(consumer2.address)).to.equal(50);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(redeemAmount);
      expect(await energyCreditTrading.totalSupply()).to.equal(mintAmount - redeemAmount);

      // Final State Verification
      const [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
      expect(price).to.equal(INITIAL_PRICE);
      expect(supply).to.equal(950); // 1000 minted - 50 redeemed
      expect(redeemed).to.equal(50);

      // Verify final balances (producer listed all credits, so has 0)
      expect(await energyCreditTrading.creditBalances(producer1.address)).to.equal(0);
      expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(200);
      expect(await energyCreditTrading.creditBalances(consumer2.address)).to.equal(50);
      
      // Verify marketplace pool: 1000 listed - 300 purchased = 700
      expect(await energyCreditTrading.marketplacePool()).to.equal(700);
    });

    it("should handle multiple producers and consumers interacting", async function () {
      // Register multiple producers
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      await energyCreditTrading.connect(admin).registerProducer(producer2.address);

      // Both producers mint credits
      await energyCreditTrading.connect(producer1).mintCredits(500);
      await energyCreditTrading.connect(producer2).mintCredits(800);

      expect(await energyCreditTrading.totalSupply()).to.equal(1300);

      // Producers list credits for sale
      await energyCreditTrading.connect(producer1).listCreditsForSale(500);
      await energyCreditTrading.connect(producer2).listCreditsForSale(800);
      expect(await energyCreditTrading.marketplacePool()).to.equal(1300);

      // Multiple consumers purchase credits
      const consumer1Purchase = 200;
      const consumer2Purchase = 150;
      const consumer3Purchase = 100;

      await energyCreditTrading.connect(consumer1).buyCredits(consumer1Purchase, {
        value: INITIAL_PRICE * BigInt(consumer1Purchase)
      });
      await energyCreditTrading.connect(consumer2).buyCredits(consumer2Purchase, {
        value: INITIAL_PRICE * BigInt(consumer2Purchase)
      });
      await energyCreditTrading.connect(consumer3).buyCredits(consumer3Purchase, {
        value: INITIAL_PRICE * BigInt(consumer3Purchase)
      });

      // Verify purchases
      expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(consumer1Purchase);
      expect(await energyCreditTrading.creditBalances(consumer2.address)).to.equal(consumer2Purchase);
      expect(await energyCreditTrading.creditBalances(consumer3.address)).to.equal(consumer3Purchase);
      expect(await energyCreditTrading.totalSold()).to.equal(450);

      // Consumers transfer credits among themselves
      await energyCreditTrading.connect(consumer1).transferCredits(consumer2.address, 50);
      await energyCreditTrading.connect(consumer2).transferCredits(consumer3.address, 75);

      // Verify transfers
      expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(150);
      expect(await energyCreditTrading.creditBalances(consumer2.address)).to.equal(125); // 150 + 50 - 75
      expect(await energyCreditTrading.creditBalances(consumer3.address)).to.equal(175); // 100 + 75

      // Multiple redemptions
      await energyCreditTrading.connect(consumer1).redeemCredits(50);
      await energyCreditTrading.connect(consumer2).redeemCredits(25);
      await energyCreditTrading.connect(consumer3).redeemCredits(75);

      // Verify final state
      expect(await energyCreditTrading.totalRedeemed()).to.equal(150);
      expect(await energyCreditTrading.totalSupply()).to.equal(1150); // 1300 - 150
      
      // Verify producer balances (they listed all credits, so have 0)
      expect(await energyCreditTrading.creditBalances(producer1.address)).to.equal(0);
      expect(await energyCreditTrading.creditBalances(producer2.address)).to.equal(0);
      
      // Verify marketplace pool
      expect(await energyCreditTrading.marketplacePool()).to.equal(850); // 1300 - 450 sold
    });

    it("should maintain market metrics consistency throughout lifecycle", async function () {
      // Register producer
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);

      // Initial state
      let [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
      expect(supply).to.equal(0);
      expect(redeemed).to.equal(0);

      // After minting
      await energyCreditTrading.connect(producer1).mintCredits(1000);
      [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
      expect(supply).to.equal(1000);
      expect(redeemed).to.equal(0);

      // List credits for sale
      await energyCreditTrading.connect(producer1).listCreditsForSale(1000);

      // After purchasing
      await energyCreditTrading.connect(consumer1).buyCredits(300, {
        value: INITIAL_PRICE * 300n
      });
      [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
      expect(supply).to.equal(1000); // Supply doesn't change on purchase
      expect(await energyCreditTrading.totalSold()).to.equal(300);

      // After redemption
      await energyCreditTrading.connect(consumer1).redeemCredits(100);
      [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
      expect(supply).to.equal(900); // 1000 - 100
      expect(redeemed).to.equal(100);

      // After more minting
      await energyCreditTrading.connect(producer1).mintCredits(500);
      await energyCreditTrading.connect(producer1).listCreditsForSale(500);
      [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
      expect(supply).to.equal(1400); // 900 + 500
      expect(redeemed).to.equal(100);

      // After more redemption
      await energyCreditTrading.connect(consumer1).redeemCredits(200);
      [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
      expect(supply).to.equal(1200); // 1400 - 200
      expect(redeemed).to.equal(300); // 100 + 200
    });

    it("should handle fund flows correctly (Ether payments and withdrawals)", async function () {
      // Register producer
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      await energyCreditTrading.connect(producer1).mintCredits(1000);
      await energyCreditTrading.connect(producer1).listCreditsForSale(1000);

      // Track initial admin balance
      const initialAdminBalance = await ethers.provider.getBalance(admin.address);

      // Multiple purchases
      const purchase1 = 100;
      const purchase2 = 200;
      const purchase3 = 150;

      await energyCreditTrading.connect(consumer1).buyCredits(purchase1, {
        value: INITIAL_PRICE * BigInt(purchase1)
      });
      await energyCreditTrading.connect(consumer2).buyCredits(purchase2, {
        value: INITIAL_PRICE * BigInt(purchase2)
      });
      await energyCreditTrading.connect(consumer3).buyCredits(purchase3, {
        value: INITIAL_PRICE * BigInt(purchase3)
      });

      // Verify contract balance
      const totalPurchased = purchase1 + purchase2 + purchase3;
      const expectedContractBalance = INITIAL_PRICE * BigInt(totalPurchased);
      expect(await ethers.provider.getBalance(energyCreditTrading.target)).to.equal(expectedContractBalance);

      // Admin withdraws funds
      const tx = await energyCreditTrading.connect(admin).withdrawFunds();
      const receipt = await tx.wait();
      const gasUsed = receipt.gasUsed * receipt.gasPrice;

      // Verify contract balance is now zero
      expect(await ethers.provider.getBalance(energyCreditTrading.target)).to.equal(0);

      // Verify admin received the funds (minus gas)
      const finalAdminBalance = await ethers.provider.getBalance(admin.address);
      expect(finalAdminBalance).to.be.closeTo(
        initialAdminBalance + expectedContractBalance - gasUsed,
        ethers.parseEther("0.0001")
      );
    });

    it("should verify totalSupply, totalSold, totalRedeemed accuracy", async function () {
      // Register two producers
      await energyCreditTrading.connect(admin).registerProducer(producer1.address);
      await energyCreditTrading.connect(admin).registerProducer(producer2.address);

      // Producer 1 mints 600 credits
      await energyCreditTrading.connect(producer1).mintCredits(600);
      expect(await energyCreditTrading.totalSupply()).to.equal(600);
      expect(await energyCreditTrading.totalSold()).to.equal(0);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(0);

      // Producer 2 mints 400 credits
      await energyCreditTrading.connect(producer2).mintCredits(400);
      expect(await energyCreditTrading.totalSupply()).to.equal(1000);
      expect(await energyCreditTrading.totalSold()).to.equal(0);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(0);

      // Producers list credits for sale (keep some for transfers)
      await energyCreditTrading.connect(producer1).listCreditsForSale(400); // Keep 200 for transfer
      await energyCreditTrading.connect(producer2).listCreditsForSale(400);
      expect(await energyCreditTrading.marketplacePool()).to.equal(800);

      // Consumer 1 buys 250 credits (buyCredits does NOT increase totalSupply, only totalSold)
      await energyCreditTrading.connect(consumer1).buyCredits(250, {
        value: INITIAL_PRICE * 250n
      });
      expect(await energyCreditTrading.totalSupply()).to.equal(1000); // No change - buyCredits doesn't affect supply
      expect(await energyCreditTrading.totalSold()).to.equal(250);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(0);

      // Consumer 2 buys 150 credits
      await energyCreditTrading.connect(consumer2).buyCredits(150, {
        value: INITIAL_PRICE * 150n
      });
      expect(await energyCreditTrading.totalSupply()).to.equal(1000); // No change
      expect(await energyCreditTrading.totalSold()).to.equal(400);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(0);

      // Consumer 1 redeems 100 credits
      await energyCreditTrading.connect(consumer1).redeemCredits(100);
      expect(await energyCreditTrading.totalSupply()).to.equal(900); // 1000 - 100
      expect(await energyCreditTrading.totalSold()).to.equal(400);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(100);

      // Producer 1 transfers 200 credits to consumer 3
      await energyCreditTrading.connect(producer1).transferCredits(consumer3.address, 200);
      expect(await energyCreditTrading.totalSupply()).to.equal(900); // No change on transfer
      expect(await energyCreditTrading.totalSold()).to.equal(400); // No change on transfer
      expect(await energyCreditTrading.totalRedeemed()).to.equal(100);

      // Consumer 3 redeems 50 credits
      await energyCreditTrading.connect(consumer3).redeemCredits(50);
      expect(await energyCreditTrading.totalSupply()).to.equal(850); // 900 - 50
      expect(await energyCreditTrading.totalSold()).to.equal(400);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(150); // 100 + 50

      // Consumer 2 redeems all 150 credits
      await energyCreditTrading.connect(consumer2).redeemCredits(150);
      expect(await energyCreditTrading.totalSupply()).to.equal(700); // 850 - 150
      expect(await energyCreditTrading.totalSold()).to.equal(400);
      expect(await energyCreditTrading.totalRedeemed()).to.equal(300); // 150 + 150

      // Final verification: Check individual balances
      const producer1Balance = await energyCreditTrading.creditBalances(producer1.address);
      const producer2Balance = await energyCreditTrading.creditBalances(producer2.address);
      const consumer1Balance = await energyCreditTrading.creditBalances(consumer1.address);
      const consumer2Balance = await energyCreditTrading.creditBalances(consumer2.address);
      const consumer3Balance = await energyCreditTrading.creditBalances(consumer3.address);
      const marketplaceBalance = await energyCreditTrading.marketplacePool();

      // Producer1: 600 minted - 400 listed - 200 transferred = 0
      expect(producer1Balance).to.equal(0);
      // Producer2: 400 minted - 400 listed = 0
      expect(producer2Balance).to.equal(0);
      // Consumer1: 250 bought - 100 redeemed = 150
      expect(consumer1Balance).to.equal(150);
      // Consumer2: 150 bought - 150 redeemed = 0
      expect(consumer2Balance).to.equal(0);
      // Consumer3: 200 received - 50 redeemed = 150
      expect(consumer3Balance).to.equal(150);

      // Total supply should be: 1000 (minted) - 300 (redeemed) = 700
      expect(await energyCreditTrading.totalSupply()).to.equal(700);
      
      // Marketplace pool: 800 listed - 400 sold = 400
      expect(marketplaceBalance).to.equal(400);
      
      // Total balances + marketplace should equal total supply
      const totalBalances = producer1Balance + producer2Balance + consumer1Balance + 
                           consumer2Balance + consumer3Balance + marketplaceBalance;
      expect(totalBalances).to.equal(700); // All credits accounted for
    });
  });
});
