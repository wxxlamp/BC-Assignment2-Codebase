const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EnergyCreditTrading", function () {
  let EnergyCreditTrading;
  let energyCredit;
  let admin;
  let producer;
  let consumer;
  let otherAccount;

  const INITIAL_PRICE = ethers.utils.parseEther("0.01"); // 0.01 ETH per credit
  const MINT_AMOUNT = ethers.BigNumber.from("100");
  const PURCHASE_AMOUNT = ethers.BigNumber.from("50");
  const TRANSFER_AMOUNT = ethers.BigNumber.from("25");

  beforeEach(async function () {
    [admin, producer, consumer, otherAccount] = await ethers.getSigners();
    
    EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
    energyCredit = await EnergyCreditTrading.deploy(INITIAL_PRICE);
    
    // Register producer
    await energyCredit.registerProducer(producer.address);
  });

  describe("Deployment", function () {
    it("Should set the right admin", async function () {
      expect(await energyCredit.admin()).to.equal(admin.address);
    });

    it("Should set the right initial price", async function () {
      expect(await energyCredit.pricePerCredit()).to.equal(INITIAL_PRICE);
    });

    it("Should have zero initial supply and redeemed", async function () {
      expect(await energyCredit.totalSupply()).to.equal(0);
      expect(await energyCredit.totalRedeemed()).to.equal(0);
    });
  });

  describe("Producer Management", function () {
    it("Should register producer successfully", async function () {
      expect(await energyCredit.isProducer(producer.address)).to.be.true;
    });

    it("Should not allow non-admin to register producer", async function () {
      await expect(
        energyCredit.connect(consumer).registerProducer(otherAccount.address)
      ).to.be.revertedWith("Only admin can call this function");
    });

    it("Should not register zero address as producer", async function () {
      await expect(
        energyCredit.registerProducer(ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid producer address");
    });

    it("Should not register already registered producer", async function () {
      await expect(
        energyCredit.registerProducer(producer.address)
      ).to.be.revertedWith("Producer already registered");
    });
  });

  describe("Credit Minting", function () {
    it("Should mint credits successfully", async function () {
      await expect(energyCredit.connect(producer).mintCredits(MINT_AMOUNT))
        .to.emit(energyCredit, "CreditsMinted")
        .withArgs(producer.address, MINT_AMOUNT);

      expect(await energyCredit.credits(producer.address)).to.equal(MINT_AMOUNT);
      expect(await energyCredit.totalSupply()).to.equal(MINT_AMOUNT);
    });

    it("Should not allow non-producer to mint", async function () {
      await expect(
        energyCredit.connect(consumer).mintCredits(MINT_AMOUNT)
      ).to.be.revertedWith("Only registered producers can call this function");
    });

    it("Should not mint zero credits", async function () {
      await expect(
        energyCredit.connect(producer).mintCredits(0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });
  });

  describe("Credit Purchasing", function () {
    it("Should purchase credits successfully", async function () {
      const cost = PURCHASE_AMOUNT.mul(INITIAL_PRICE);
      
      await expect(
        energyCredit.connect(consumer).buyCredits(PURCHASE_AMOUNT, { value: cost })
      )
        .to.emit(energyCredit, "CreditsPurchased")
        .withArgs(consumer.address, PURCHASE_AMOUNT, cost);

      expect(await energyCredit.credits(consumer.address)).to.equal(PURCHASE_AMOUNT);
      expect(await energyCredit.totalSupply()).to.equal(PURCHASE_AMOUNT);
    });

    it("Should refund excess Ether", async function () {
      const cost = PURCHASE_AMOUNT.mul(INITIAL_PRICE);
      const excessAmount = ethers.utils.parseEther("0.1");
      const totalValue = cost.add(excessAmount);

      const initialBalance = await ethers.provider.getBalance(consumer.address);
      
      const tx = await energyCredit.connect(consumer).buyCredits(PURCHASE_AMOUNT, { 
        value: totalValue 
      });
      const receipt = await tx.wait();

      const gasCost = receipt.gasUsed.mul(receipt.effectiveGasPrice);
      const finalBalance = await ethers.provider.getBalance(consumer.address);

      const expectedBalance = initialBalance.sub(cost).sub(gasCost);
      
      const difference = finalBalance.sub(expectedBalance).abs();
      expect(difference.lte(ethers.utils.parseEther("0.001"))).to.be.true;
    });

    it("Should not purchase with insufficient Ether", async function () {
      const cost = PURCHASE_AMOUNT.mul(INITIAL_PRICE);
      const insufficientCost = cost.sub(1); 
      
      await expect(
        energyCredit.connect(consumer).buyCredits(PURCHASE_AMOUNT, { 
          value: insufficientCost 
        })
      ).to.be.revertedWith("Insufficient Ether sent");
    });

    it("Should not purchase zero credits", async function () {
      await expect(
        energyCredit.connect(consumer).buyCredits(0, { value: INITIAL_PRICE })
      ).to.be.revertedWith("Amount must be greater than 0");
    });
  });

  describe("Credit Transfer", function () {
    beforeEach(async function () {
      // Mint some credits to producer first
      await energyCredit.connect(producer).mintCredits(MINT_AMOUNT);
    });

    it("Should transfer credits successfully", async function () {
      await expect(
        energyCredit.connect(producer).transferCredits(consumer.address, TRANSFER_AMOUNT)
      )
        .to.emit(energyCredit, "CreditsTransferred")
        .withArgs(producer.address, consumer.address, TRANSFER_AMOUNT);

      expect(await energyCredit.credits(producer.address)).to.equal(MINT_AMOUNT.sub(TRANSFER_AMOUNT));
      expect(await energyCredit.credits(consumer.address)).to.equal(TRANSFER_AMOUNT);
    });

    it("Should not transfer to zero address", async function () {
      await expect(
        energyCredit.connect(producer).transferCredits(ethers.constants.AddressZero, TRANSFER_AMOUNT)
      ).to.be.revertedWith("Invalid recipient address");
    });

    it("Should not transfer zero credits", async function () {
      await expect(
        energyCredit.connect(producer).transferCredits(consumer.address, 0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should not transfer with insufficient credits", async function () {
      const excessiveAmount = MINT_AMOUNT.add(1);
      await expect(
        energyCredit.connect(producer).transferCredits(consumer.address, excessiveAmount)
      ).to.be.revertedWith("Insufficient credits");
    });
  });

  describe("Credit Redemption", function () {
    beforeEach(async function () {
      // Mint some credits to producer first
      await energyCredit.connect(producer).mintCredits(MINT_AMOUNT);
    });

    it("Should redeem credits successfully", async function () {
      await expect(
        energyCredit.connect(producer).redeemCredits(TRANSFER_AMOUNT)
      )
        .to.emit(energyCredit, "CreditsRedeemed")
        .withArgs(producer.address, TRANSFER_AMOUNT);

      expect(await energyCredit.credits(producer.address)).to.equal(MINT_AMOUNT.sub(TRANSFER_AMOUNT));
      expect(await energyCredit.totalSupply()).to.equal(MINT_AMOUNT.sub(TRANSFER_AMOUNT));
      expect(await energyCredit.totalRedeemed()).to.equal(TRANSFER_AMOUNT);
    });

    it("Should not redeem zero credits", async function () {
      await expect(
        energyCredit.connect(producer).redeemCredits(0)
      ).to.be.revertedWith("Amount must be greater than 0");
    });

    it("Should not redeem with insufficient credits", async function () {
      const excessiveAmount = MINT_AMOUNT.add(1);
      await expect(
        energyCredit.connect(producer).redeemCredits(excessiveAmount)
      ).to.be.revertedWith("Insufficient credits");
    });
  });

  describe("Admin Functions", function () {
    it("Should update price successfully", async function () {
      const newPrice = ethers.utils.parseEther("0.02");
      
      await expect(energyCredit.setPrice(newPrice))
        .to.emit(energyCredit, "PriceUpdated")
        .withArgs(newPrice);

      expect(await energyCredit.pricePerCredit()).to.equal(newPrice);
    });

    it("Should not allow non-admin to set price", async function () {
      const newPrice = ethers.utils.parseEther("0.02");
      
      await expect(
        energyCredit.connect(consumer).setPrice(newPrice)
      ).to.be.revertedWith("Only admin can call this function");
    });

    it("Should not set zero price", async function () {
      await expect(
        energyCredit.setPrice(0)
      ).to.be.revertedWith("Price must be greater than 0");
    });

    it("Should transfer admin successfully", async function () {
      await expect(energyCredit.transferAdmin(otherAccount.address))
        .to.emit(energyCredit, "AdminChanged")
        .withArgs(admin.address, otherAccount.address);

      expect(await energyCredit.admin()).to.equal(otherAccount.address);
    });

    it("Should not transfer admin to zero address", async function () {
      await expect(
        energyCredit.transferAdmin(ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid admin address");
    });

    it("Should not transfer admin to current admin", async function () {
      await expect(
        energyCredit.transferAdmin(admin.address)
      ).to.be.revertedWith("New admin must be different");
    });
  });

  describe("Withdrawal", function () {
    it("Should withdraw funds successfully", async function () {
      // First purchase some credits to add funds to contract
      const cost = PURCHASE_AMOUNT.mul(INITIAL_PRICE);
      await energyCredit.connect(consumer).buyCredits(PURCHASE_AMOUNT, { value: cost });

      const contractBalanceBefore = await ethers.provider.getBalance(energyCredit.address);
      const adminBalanceBefore = await ethers.provider.getBalance(admin.address);

      const tx = await energyCredit.withdraw();
      const receipt = await tx.wait();
      const gasCost = receipt.gasUsed.mul(receipt.effectiveGasPrice);

      const contractBalanceAfter = await ethers.provider.getBalance(energyCredit.address);
      const adminBalanceAfter = await ethers.provider.getBalance(admin.address);

      expect(contractBalanceAfter).to.equal(0);
      
      const balanceIncrease = adminBalanceAfter.sub(adminBalanceBefore);
      const expectedIncrease = cost.sub(gasCost);
      expect(balanceIncrease).to.equal(expectedIncrease);
    });

    it("Should not allow non-admin to withdraw", async function () {
      await expect(
        energyCredit.connect(consumer).withdraw()
      ).to.be.revertedWith("Only admin can call this function");
    });

    it("Should not withdraw when no funds available", async function () {
      await expect(
        energyCredit.withdraw()
      ).to.be.revertedWith("No funds to withdraw");
    });
  });

  describe("View Functions", function () {
    it("Should return correct market summary", async function () {
      // Mint and redeem some credits
      await energyCredit.connect(producer).mintCredits(MINT_AMOUNT);
      await energyCredit.connect(producer).redeemCredits(TRANSFER_AMOUNT);

      const [price, supply, redeemed] = await energyCredit.getMarketSummary();

      expect(price).to.equal(INITIAL_PRICE);
      expect(supply).to.equal(MINT_AMOUNT.sub(TRANSFER_AMOUNT));
      expect(redeemed).to.equal(TRANSFER_AMOUNT);
    });

    it("Should return correct credit balance", async function () {
      await energyCredit.connect(producer).mintCredits(MINT_AMOUNT);
      
      const balance = await energyCredit.getCreditBalance(producer.address);
      expect(balance).to.equal(MINT_AMOUNT);
    });
  });

  describe("Receive Function", function () {
    it("Should accept Ether via receive function", async function () {
      const sendAmount = ethers.utils.parseEther("1.0");
      
      // Send Ether directly to contract
      await consumer.sendTransaction({
        to: energyCredit.address,
        value: sendAmount
      });

      const contractBalance = await ethers.provider.getBalance(energyCredit.address);
      expect(contractBalance).to.equal(sendAmount);
    });
  });
});