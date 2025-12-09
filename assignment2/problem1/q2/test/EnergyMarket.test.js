const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DecentralizedEnergyCreditMarket", function () {
  let Market;
  let market;
  let admin, producer, consumer, other;
  const INITIAL_PRICE = ethers.parseEther("0.01"); // 0.01 ETH per credit

  beforeEach(async function () {
    [admin, producer, consumer, other] = await ethers.getSigners();
    Market = await ethers.getContractFactory("DecentralizedEnergyCreditMarket");
    // 部署时传入初始价格
    market = await Market.deploy(INITIAL_PRICE);
    await market.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should set the correct admin and price", async function () {
      expect(await market.admin()).to.equal(admin.address);
      expect(await market.pricePerCredit()).to.equal(INITIAL_PRICE);
    });
  });

  describe("Producer Management", function () {
    it("Should allow admin to register producer", async function () {
      await market.connect(admin).registerProducer(producer.address);
      expect(await market.isProducer(producer.address)).to.be.true;
    });

    it("Should fail if non-admin tries to register", async function () {
      await expect(
        market.connect(consumer).registerProducer(other.address)
      ).to.be.revertedWith("DecentralizedEnergyCreditMarket: Only admin");
    });
  });

  describe("Minting", function () {
    beforeEach(async function () {
      await market.connect(admin).registerProducer(producer.address);
    });

    it("Should allow producer to mint credits", async function () {
      await market.connect(producer).mintCredits(100);
      expect(await market.totalSupply()).to.equal(100);
      expect(await market.balances(producer.address)).to.equal(100);
    });

    it("Should fail if non-producer tries to mint", async function () {
      await expect(
        market.connect(consumer).mintCredits(100)
      ).to.be.revertedWith("DecentralizedEnergyCreditMarket: Not a registered producer");
    });
  });

  describe("Buying and Trading", function () {
    it("Should allow users to buy credits with exact ETH", async function () {
      const amount = 10n; // 买10个
      const cost = INITIAL_PRICE * amount;

      // 检查购买
      await expect(
        market.connect(consumer).buyCredits(amount, { value: cost })
      ).to.changeEtherBalance(consumer, -cost); // 检查钱扣没扣

      expect(await market.balances(consumer.address)).to.equal(amount);
    });

    it("Should fail if ETH sent is incorrect", async function () {
      const amount = 10n;
      const cost = INITIAL_PRICE * amount;
      // 少付一点钱
      await expect(
        market.connect(consumer).buyCredits(amount, { value: cost - 1n })
      ).to.be.revertedWith("Sent Ether does not match credit cost");
    });

    it("Should allow transferring credits", async function () {
      // 先买点
      const amount = 10n;
      await market.connect(consumer).buyCredits(amount, { value: INITIAL_PRICE * amount });
      
      // 转给别人
      await market.connect(consumer).transferCredits(other.address, 5n);
      
      expect(await market.balances(consumer.address)).to.equal(5n);
      expect(await market.balances(other.address)).to.equal(5n);
    });
  });

  describe("Redeeming", function () {
    it("Should allow redeeming credits", async function () {
        const amount = 10n;
        await market.connect(consumer).buyCredits(amount, { value: INITIAL_PRICE * amount });

        await expect(market.connect(consumer).redeemCredits(5n))
            .to.emit(market, "CreditsRedeemed")
            .withArgs(consumer.address, 5n);
        
        expect(await market.totalRedeemed()).to.equal(5n);
        expect(await market.balances(consumer.address)).to.equal(5n);
    });
  });
   describe("Admin Withdraw", function () {
    it("Should allow admin to withdraw ETH", async function () {
       // 让用户先买点东西，合约里就有钱了
       await market.connect(consumer).buyCredits(10n, { value: INITIAL_PRICE * 10n });
       
       // 试图调用 withdraw (现在合约里还没写这个函数，肯定报错)
       // 我们假设合约应该有 withdraw 函数
       await expect(market.connect(admin).withdraw()).not.to.be.reverted;
    });
  });
});
