const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("ECT_Platform", function () {
  let ectPlatform;
  let owner, producer1, producer2, buyer1, buyer2;

  beforeEach(async function () {
    [owner, producer1, producer2, buyer1, buyer2] = await ethers.getSigners();
    
    const ECT_Platform = await ethers.getContractFactory("ECT_Platform");
    ectPlatform = await ECT_Platform.deploy();
    await ectPlatform.deployed();
    
    console.log("ECT_Platform deployed at:" + ectPlatform.address);
  });

//===========UNIT TEST================/

  it("test deployment and initial values", async function () {
    expect(await ectPlatform.owner()).to.equal(owner.address);
    expect(await ectPlatform.enery_unit()).to.equal(1000);
    expect(await ectPlatform.credit_price_unit()).to.equal(ethers.utils.parseEther("0.000000000001"));
    expect(await ectPlatform.totalSupply()).to.equal(0);
    expect(await ectPlatform.totalRedeemed()).to.equal(0);
  });

  it("test owner transfer", async function () {
    const transferTx = await ectPlatform.transferOwner(producer1.address);
    await transferTx.wait();
    
    expect(await ectPlatform.owner()).to.equal(producer1.address);
  });

  it("test producer registration", async function () {
    const registerTx = await ectPlatform.registerProducer(producer1.address);
    await registerTx.wait();
    
    expect(await ectPlatform.authorized_companies(producer1.address)).to.equal(true);
    
    const producers = await ectPlatform.getProducerList();
    expect(producers[0]).to.equal(producer1.address);
  });

  it("test producer unregistration", async function () {
    // Register first
    await ectPlatform.registerProducer(producer1.address);
    
    // Then unregister
    const unregisterTx = await ectPlatform.unregisterProducer(producer1.address);
    await unregisterTx.wait();
    
    expect(await ectPlatform.authorized_companies(producer1.address)).to.equal(false);
    
    const producers = await ectPlatform.getProducerList();
    expect(producers.length).to.equal(0);
  });

  it("test price adjustment by owner", async function () {
    const newPrice = ethers.utils.parseEther("0.000002");
    const adjustTx = await ectPlatform.adjustPrice(newPrice);
    await adjustTx.wait();
    
    expect(await ectPlatform.credit_price_unit()).to.equal(newPrice);
  });

  it("test credit minting by producer", async function () {
    // Register producer first
    await ectPlatform.registerProducer(producer1.address);
    
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    const mintAmount = 1000;
    
    const mintTx = await ectPlatformAsProducer.mintCredits(mintAmount);
    await mintTx.wait();
    
    expect(await ectPlatform.getBalance(producer1.address)).to.equal(mintAmount);
    expect(await ectPlatform.issued_counter(producer1.address)).to.equal(mintAmount);
    expect(await ectPlatform.totalSupply()).to.equal(mintAmount);
  });

  it("test buyer approval by producer", async function () {
    // Register producer and mint credits
    await ectPlatform.registerProducer(producer1.address);
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    await ectPlatformAsProducer.mintCredits(1000);
    
    const approveAmount = 500;
    const approveTx = await ectPlatformAsProducer.approveBuyer(buyer1.address, approveAmount);
    await approveTx.wait();
    const ectPlatformAsBuyer1 = ectPlatform.connect(buyer1);
    expect(await ectPlatformAsBuyer1.getAllowanceFrom(producer1.address)).to.equal(approveAmount);
  });

  it("test credit purchase", async function () {
    // Setup: register producer, mint credits, approve buyer
    await ectPlatform.registerProducer(producer1.address);
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    await ectPlatformAsProducer.mintCredits(1000);
    await ectPlatformAsProducer.approveBuyer(buyer1.address, 500);
    
    const ectPlatformAsBuyer = ectPlatform.connect(buyer1);
    const purchaseAmount = 300;
    const price = await ectPlatform.calculatePrice(purchaseAmount);
    
    // Purchase credits
    const purchaseTx = await ectPlatformAsBuyer.buyCredits(purchaseAmount, producer1.address, {
        value: price
    });
    await purchaseTx.wait();
    
    // Verify balances and counters
    expect(await ectPlatform.getBalance(buyer1.address)).to.equal(purchaseAmount);
    expect(await ectPlatform.getBalance(producer1.address)).to.equal(1000 - purchaseAmount);
    expect(await ectPlatform.sold_counter(producer1.address)).to.equal(purchaseAmount);
    
    // check allowance
    expect(await ectPlatformAsBuyer.getAllowanceFrom(producer1.address)).to.equal(500 - purchaseAmount);
    });

  it("test credit transfer between users", async function () {
    // Setup: get some credits first
    await ectPlatform.registerProducer(producer1.address);
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    await ectPlatformAsProducer.mintCredits(1000);
    await ectPlatformAsProducer.approveBuyer(buyer1.address, 500);
    
    const ectPlatformAsBuyer1 = ectPlatform.connect(buyer1);
    const purchaseAmount = 300;
    const price = await ectPlatform.calculatePrice(purchaseAmount);
    await ectPlatformAsBuyer1.buyCredits(purchaseAmount, producer1.address, { value: price });
    
    // Transfer credits from buyer1 to buyer2
    const transferAmount = 100;
    const transferTx = await ectPlatformAsBuyer1.transferCredits(buyer2.address, transferAmount);
    await transferTx.wait();
    
    expect(await ectPlatform.getBalance(buyer1.address)).to.equal(purchaseAmount - transferAmount);
    expect(await ectPlatform.getBalance(buyer2.address)).to.equal(transferAmount);
  });

  it("test credit redemption", async function () {
    // Setup: get some credits
    await ectPlatform.registerProducer(producer1.address);
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    await ectPlatformAsProducer.mintCredits(1000);
    await ectPlatformAsProducer.approveBuyer(buyer1.address, 500);
    
    const ectPlatformAsBuyer = ectPlatform.connect(buyer1);
    const purchaseAmount = 300;
    const price = await ectPlatform.calculatePrice(purchaseAmount);
    await ectPlatformAsBuyer.buyCredits(purchaseAmount, producer1.address, { value: price });
    
    // Redeem credits
    const redeemAmount = 200;
    const redeemTx = await ectPlatformAsBuyer.redeemCredits(redeemAmount);
    await redeemTx.wait();
    
    expect(await ectPlatform.getBalance(buyer1.address)).to.equal(purchaseAmount - redeemAmount);
    expect(await ectPlatform.redeemed_counter(buyer1.address)).to.equal(redeemAmount);
    expect(await ectPlatform.totalRedeemed()).to.equal(redeemAmount);
    expect(await ectPlatform.totalSupply()).to.equal(1000 - redeemAmount);
  });

  it("test market summary", async function () {
    // Do some operations to change state
    await ectPlatform.registerProducer(producer1.address);
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    await ectPlatformAsProducer.mintCredits(1000);
    await ectPlatformAsProducer.approveBuyer(buyer1.address, 500);
    
    const ectPlatformAsBuyer = ectPlatform.connect(buyer1);
    const purchaseAmount = 300;
    const price = await ectPlatform.calculatePrice(purchaseAmount);
    await ectPlatformAsBuyer.buyCredits(purchaseAmount, producer1.address, { value: price });
    
    await ectPlatformAsBuyer.redeemCredits(100);
    
    const [marketPrice, totalSupply, totalRedeemed] = await ectPlatform.getMarketSummary();
    
    expect(marketPrice).to.equal(await ectPlatform.credit_price_unit());
    expect(totalSupply).to.equal(900); // 1000 minted - 100 redeemed
    expect(totalRedeemed).to.equal(100);
  });

  it("test price calculation", async function () {
    const amount = 150;
    const expectedPrice = (await ectPlatform.credit_price_unit()).mul(amount);
    const calculatedPrice = await ectPlatform.calculatePrice(amount);
    
    expect(calculatedPrice).to.equal(expectedPrice);
  });

  it("test multiple producers", async function () {
    // Register multiple producers
    await ectPlatform.registerProducer(producer1.address);
    await ectPlatform.registerProducer(producer2.address);
    
    const producers = await ectPlatform.getProducerList();
    expect(producers.length).to.equal(2);
    expect(producers[0]).to.equal(producer1.address);
    expect(producers[1]).to.equal(producer2.address);
  });

  it("test only owner restrictions", async function () {
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    
    // Should fail when non-owner tries to transfer ownership
    await expect(ectPlatformAsProducer.transferOwner(producer2.address))
      .to.be.revertedWith("Only contract owner can call this function");
    
    // Should fail when non-owner tries to register producer
    await expect(ectPlatformAsProducer.registerProducer(producer2.address))
      .to.be.revertedWith("Only contract owner can call this function");
    
    // Should fail when non-owner tries to adjust price
    await expect(ectPlatformAsProducer.adjustPrice(ethers.utils.parseEther("0.000002")))
      .to.be.revertedWith("Only contract owner can call this function");
  });

  it("test only producer restrictions", async function () {
    const ectPlatformAsBuyer = ectPlatform.connect(buyer1);
    
    // Should fail when non-producer tries to mint credits
    await expect(ectPlatformAsBuyer.mintCredits(1000))
      .to.be.revertedWith("Caller is not an authorized producer");
    
    // Should fail when non-producer tries to approve buyer
    await expect(ectPlatformAsBuyer.approveBuyer(buyer2.address, 500))
      .to.be.revertedWith("Caller is not an authorized producer");
  });

  it("test purchase with insufficient allowance", async function () {
    await ectPlatform.registerProducer(producer1.address);
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    await ectPlatformAsProducer.mintCredits(1000);
    await ectPlatformAsProducer.approveBuyer(buyer1.address, 100); // Only approve 100
    
    const ectPlatformAsBuyer = ectPlatform.connect(buyer1);
    const price = await ectPlatform.calculatePrice(200); // Try to buy 200
    
    await expect(ectPlatformAsBuyer.buyCredits(200, producer1.address, { value: price }))
      .to.be.revertedWith("not approved by source company");
  });

    it("test purchase with insufficient balance", async function () {
    await ectPlatform.registerProducer(producer1.address);
    const ectPlatformAsProducer = ectPlatform.connect(producer1);
    await ectPlatformAsProducer.mintCredits(100);
    await ectPlatformAsProducer.approveBuyer(buyer1.address, 200);

    const ectPlatformAsBuyer = ectPlatform.connect(buyer1);
    const price = await ectPlatform.calculatePrice(200);
    await expect(ectPlatformAsBuyer.buyCredits(200, producer1.address, { value: price }))
      .to.be.revertedWith("source company does not have enough credits");
  });

    
});
//=====================INTEGRATION TEST========================//
describe("ECT_Platform - Integration Tests (Producer-Only Purchases)", function () {
  let ectPlatform;
  let owner, producer1, producer2, distributor, retailer, consumer1, consumer2, consumer3;

  beforeEach(async function () {
    [owner, producer1, producer2, distributor, retailer, consumer1, consumer2, consumer3] = await ethers.getSigners();
    
    const ECT_Platform = await ethers.getContractFactory("ECT_Platform");
    ectPlatform = await ECT_Platform.deploy();
    await ectPlatform.deployed();
  });

  it("should handle complete  workflow", async function () {
    console.log("=== Complete  Workflow ===");
    
    // 1. Register multiple energy producers
    console.log("1. Registering energy producers");
    await ectPlatform.registerProducer(producer1.address);
    await ectPlatform.registerProducer(producer2.address);
    
    // 2. Producers generate energy and mint credits
    console.log("2. Producers mint energy credits");
    const ectPlatformAsProducer1 = ectPlatform.connect(producer1);
    const ectPlatformAsProducer2 = ectPlatform.connect(producer2);
    
    await ectPlatformAsProducer1.mintCredits(10000);
    await ectPlatformAsProducer2.mintCredits(8000);
    
    console.log("Producer 1 balance:", (await ectPlatform.getBalance(producer1.address)).toString());
    console.log("Producer 2 balance:", (await ectPlatform.getBalance(producer2.address)).toString());
    
    // 3. Distributors buy directly from producers
    console.log("3. Distributors buying directly from producers");
    const ectPlatformAsDistributor = ectPlatform.connect(distributor);
    
    // Producer 1 approves distributor
    await ectPlatformAsProducer1.approveBuyer(distributor.address, 4000);
    const distributorPrice1 = await ectPlatform.calculatePrice(4000);
    await ectPlatformAsDistributor.buyCredits(4000, producer1.address, { value: distributorPrice1 });
    
    // Producer 2 approves distributor
    await ectPlatformAsProducer2.approveBuyer(distributor.address, 3000);
    const distributorPrice2 = await ectPlatform.calculatePrice(3000);
    await ectPlatformAsDistributor.buyCredits(3000, producer2.address, { value: distributorPrice2 });
    
    console.log("Distributor balance:", (await ectPlatform.getBalance(distributor.address)).toString());
    
    // 4. Retailers buy directly from producers
    console.log("4. Retailers buying directly from producers");
    const ectPlatformAsRetailer = ectPlatform.connect(retailer);
    
    // Producer 1 approves retailer
    await ectPlatformAsProducer1.approveBuyer(retailer.address, 2000);
    const retailerPrice1 = await ectPlatform.calculatePrice(2000);
    await ectPlatformAsRetailer.buyCredits(2000, producer1.address, { value: retailerPrice1 });
    
    // Producer 2 approves retailer
    await ectPlatformAsProducer2.approveBuyer(retailer.address, 1500);
    const retailerPrice2 = await ectPlatform.calculatePrice(1500);
    await ectPlatformAsRetailer.buyCredits(1500, producer2.address, { value: retailerPrice2 });
    
    console.log("Retailer balance:", (await ectPlatform.getBalance(retailer.address)).toString());
    
    // 5. Consumers buy directly from producers
    console.log("5. Consumers buying directly from producers...");
    
    // Consumer 1 buys from Producer 1
    const ectPlatformAsConsumer1 = ectPlatform.connect(consumer1);
    await ectPlatformAsProducer1.approveBuyer(consumer1.address, 1000);
    const consumer1Price = await ectPlatform.calculatePrice(1000);
    await ectPlatformAsConsumer1.buyCredits(1000, producer1.address, { value: consumer1Price });
    
    // Consumer 2 buys from Producer 2
    const ectPlatformAsConsumer2 = ectPlatform.connect(consumer2);
    await ectPlatformAsProducer2.approveBuyer(consumer2.address, 800);
    const consumer2Price = await ectPlatform.calculatePrice(800);
    await ectPlatformAsConsumer2.buyCredits(800, producer2.address, { value: consumer2Price });
    
    // Consumer 3 buys from Producer 1
    const ectPlatformAsConsumer3 = ectPlatform.connect(consumer3);
    await ectPlatformAsProducer1.approveBuyer(consumer3.address, 500);
    const consumer3Price = await ectPlatform.calculatePrice(500);
    await ectPlatformAsConsumer3.buyCredits(500, producer1.address, { value: consumer3Price });
    
    console.log("Consumer 1 balance:", (await ectPlatform.getBalance(consumer1.address)).toString());
    console.log("Consumer 2 balance:", (await ectPlatform.getBalance(consumer2.address)).toString());
    console.log("Consumer 3 balance:", (await ectPlatform.getBalance(consumer3.address)).toString());
    
    // 6. Verify producer sales statistics
    console.log("6. Verifying producer sales statistics...");
    
    const producer1Sold = await ectPlatform.sold_counter(producer1.address);
    const producer2Sold = await ectPlatform.sold_counter(producer2.address);
    
    console.log("Producer 1 total sales:", producer1Sold.toString());
    console.log("Producer 2 total sales:", producer2Sold.toString());
    
    // 7. Verify final balances
    console.log("7. Verifying final balances...");
    
    expect(await ectPlatform.getBalance(producer1.address)).to.equal(10000 - 4000 - 2000 - 1000 - 500); // 2500
    expect(await ectPlatform.getBalance(producer2.address)).to.equal(8000 - 3000 - 1500 - 800); // 2700
    expect(await ectPlatform.getBalance(distributor.address)).to.equal(4000 + 3000); // 7000
    expect(await ectPlatform.getBalance(retailer.address)).to.equal(2000 + 1500); // 3500
    expect(await ectPlatform.getBalance(consumer1.address)).to.equal(1000);
    expect(await ectPlatform.getBalance(consumer2.address)).to.equal(800);
    expect(await ectPlatform.getBalance(consumer3.address)).to.equal(500);
    
    console.log("=== Test Completed ===");
  });

  it("should handle market dynamics with price adjustments", async function () {
    console.log("=== Market Dynamics with Price Adjustments ===");
    
    // Register producers
    await ectPlatform.registerProducer(producer1.address);
    await ectPlatform.registerProducer(producer2.address);
    
    const ectPlatformAsProducer1 = ectPlatform.connect(producer1);
    const ectPlatformAsProducer2 = ectPlatform.connect(producer2);
    
    // Initial production
    console.log("Initial production phase");
    await ectPlatformAsProducer1.mintCredits(6000);
    await ectPlatformAsProducer2.mintCredits(4000);
    
    // Phase 1: Normal market demand
    console.log("Phase 1: Normal market demand");
    
    // Distributor purchases at normal price
    const ectPlatformAsDistributor = ectPlatform.connect(distributor);
    await ectPlatformAsProducer1.approveBuyer(distributor.address, 2000);
    const phase1Price = await ectPlatform.calculatePrice(2000);
    await ectPlatformAsDistributor.buyCredits(2000, producer1.address, { value: phase1Price });
    
    console.log("Phase 1 purchase - 2000 credits at normal price");
    
    // Phase 2: High demand - price increase
    console.log("Phase 2: High demand - adjusting price upward");
    const highPrice = ethers.utils.parseEther("0.000002"); // Double the price
    await ectPlatform.adjustPrice(highPrice);
    
    // Retailer purchases at higher price
    const ectPlatformAsRetailer = ectPlatform.connect(retailer);
    await ectPlatformAsProducer2.approveBuyer(retailer.address, 1500);
    const phase2Price = await ectPlatform.calculatePrice(1500);
    await ectPlatformAsRetailer.buyCredits(1500, producer2.address, { value: phase2Price });
    
    console.log("Phase 2 purchase - 1500 credits at higher price");
    
    // Phase 3: Low demand - price decrease
    console.log("Phase 3: Low demand - adjusting price downward");
    const lowPrice = ethers.utils.parseEther("0.0000005"); // Half the original price
    await ectPlatform.adjustPrice(lowPrice);
    
    // Consumer purchases at lower price
    const ectPlatformAsConsumer = ectPlatform.connect(consumer1);
    await ectPlatformAsProducer1.approveBuyer(consumer1.address, 1000);
    const phase3Price = await ectPlatform.calculatePrice(1000);
    await ectPlatformAsConsumer.buyCredits(1000, producer1.address, { value: phase3Price });
    
    console.log("Phase 3 purchase - 1000 credits at lower price");
    
    // Verify price impact on purchases
    const currentPrice = await ectPlatform.credit_price_unit();
    console.log("Final price per credit:", ethers.utils.formatEther(currentPrice), "ETH");
    
    // Verify balances
    expect(await ectPlatform.getBalance(producer1.address)).to.equal(6000 - 2000 - 1000); // 3000
    expect(await ectPlatform.getBalance(producer2.address)).to.equal(4000 - 1500); // 2500
    expect(await ectPlatform.getBalance(distributor.address)).to.equal(2000);
    expect(await ectPlatform.getBalance(retailer.address)).to.equal(1500);
    expect(await ectPlatform.getBalance(consumer1.address)).to.equal(1000);
    
    console.log("=== Test Completed ===");
  });
});