const { expect } = require("chai");

describe("EnergyCreditMarket", function () {
  it("should let admin register producers, mint credits, and allow users to buy", async function () {
    const [admin, producer, buyer] = await ethers.getSigners();

    // Deploy the market contract with an initial price of 0.01 ether per credit
    const Market = await ethers.getContractFactory("EnergyCreditMarket");
    const market = await Market.deploy(ethers.parseEther("0.01"));
    await market.waitForDeployment();

    // Admin registers a producer
    await market.connect(admin).registerProducer(producer.address);
    const isProd = await market.isProducer(producer.address);
    expect(isProd).to.be.true;

    // Producer mints 100 credits
    await market.connect(producer).mintCredits(100);
    const pBal = await market.getBalance(producer.address);
    expect(pBal).to.equal(100);

    // Admin updates the credit price
    await market.connect(admin).setPrice(ethers.parseEther("0.02"));
    const newPrice = await market.pricePerCredit();
    expect(newPrice).to.equal(ethers.parseEther("0.02"));

    // Buyer purchases 10 credits with 0.2 ETH
    const buyAmount = 10n;
    const cost = newPrice * buyAmount;
    await market.connect(buyer).buyCredits(buyAmount, { value: cost });

    const buyerBal = await market.getBalance(buyer.address);
    expect(buyerBal).to.equal(buyAmount);

    // Verify market total supply tracking logic
    const [price, supply, redeemed] = await market.getMarketSummary();
    expect(price).to.equal(newPrice);
    expect(supply).to.equal(110n); // 100 minted + 10 bought
    expect(redeemed).to.equal(0);
  });
});
