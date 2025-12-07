const { expect } = require('chai');
const { ethers } = require('hardhat');

describe('EnergyCreditTrading Contract Tests', function () {
    let energyCreditTrading;
    let admin, producer1, producer2, consumer1, consumer2, unauthorizedUser;
    
    const INITIAL_PRICE = ethers.utils.parseEther("0.01"); // 0.01 ETH per credit
    const CREDIT_AMOUNT = 100;

    beforeEach(async function () {
        [admin, producer1, producer2, consumer1, consumer2, unauthorizedUser] = await ethers.getSigners();
        
        const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
        energyCreditTrading = await EnergyCreditTrading.deploy(INITIAL_PRICE);
        await energyCreditTrading.deployed();
    });

    describe('Contract Initialization', function () {
        it('Should set deployer as admin', async function () {
            expect(await energyCreditTrading.admin()).to.equal(admin.address);
        });

        it('Should set initial credit price correctly', async function () {
            expect(await energyCreditTrading.creditPrice()).to.equal(INITIAL_PRICE);
        });
    });

    describe('Producer Registration', function () {
        it('Should allow admin to register producers', async function () {
            await expect(energyCreditTrading.connect(admin).registerProducer(producer1.address))
                .to.emit(energyCreditTrading, "ProducerRegistered")
                .withArgs(producer1.address);
            
            expect(await energyCreditTrading.registeredProducers(producer1.address)).to.be.true;
        });

        it('Should reject producer registration from non-admin', async function () {
            await expect(energyCreditTrading.connect(producer1).registerProducer(producer2.address))
                .to.be.revertedWith("Only admin can perform this action");
        });

        it('Should prevent duplicate producer registration', async function () {
            await energyCreditTrading.connect(admin).registerProducer(producer1.address);
            
            await expect(energyCreditTrading.connect(admin).registerProducer(producer1.address))
                .to.be.revertedWith("Producer is already registered");
        });
    });

    describe('Credit Minting', function () {
        beforeEach(async function () {
            await energyCreditTrading.connect(admin).registerProducer(producer1.address);
        });

        it('Should allow registered producers to mint credits', async function () {
            await expect(energyCreditTrading.connect(producer1).mintCredits(CREDIT_AMOUNT))
                .to.emit(energyCreditTrading, "CreditsMinted")
                .withArgs(producer1.address, CREDIT_AMOUNT);
            
            expect(await energyCreditTrading.creditBalances(producer1.address)).to.equal(CREDIT_AMOUNT);
            expect(await energyCreditTrading.totalSupply()).to.equal(CREDIT_AMOUNT);
        });

        it('Should reject credit minting from unregistered producers', async function () {
            await expect(energyCreditTrading.connect(producer2).mintCredits(CREDIT_AMOUNT))
                .to.be.revertedWith("Only registered producers can perform this action");
        });
    });

    describe('Credit Purchasing', function () {
        const purchaseAmount = 10;
        const requiredPayment = INITIAL_PRICE.mul(purchaseAmount);

        it('Should allow users to purchase credits with correct payment', async function () {
            await expect(energyCreditTrading.connect(consumer1).buyCredits(purchaseAmount, { value: requiredPayment }))
                .to.emit(energyCreditTrading, "CreditsPurchased")
                .withArgs(consumer1.address, purchaseAmount, requiredPayment);
            
            expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(purchaseAmount);
        });

        it('Should reject purchases with insufficient payment', async function () {
            const insufficientPayment = requiredPayment.div(2);
            
            await expect(energyCreditTrading.connect(consumer1).buyCredits(purchaseAmount, { value: insufficientPayment }))
                .to.be.revertedWith("Insufficient Ether sent");
        });

        it('Should refund excess payment', async function () {
            const excessPayment = requiredPayment.mul(2);
            const initialBalance = await ethers.provider.getBalance(consumer1.address);
            
            const tx = await energyCreditTrading.connect(consumer1).buyCredits(purchaseAmount, { value: excessPayment });
            const receipt = await tx.wait();
            const gasUsed = receipt.gasUsed.mul(receipt.effectiveGasPrice);
            
            const finalBalance = await ethers.provider.getBalance(consumer1.address);
            const expectedBalance = initialBalance.sub(requiredPayment).sub(gasUsed);
            
            expect(finalBalance).to.be.closeTo(expectedBalance, ethers.utils.parseEther("0.001"));
        });
    });

    describe('Credit Transfer and Redemption', function () {
        beforeEach(async function () {
            // Setup: mint credits for producer and transfer to consumer
            await energyCreditTrading.connect(admin).registerProducer(producer1.address);
            await energyCreditTrading.connect(producer1).mintCredits(CREDIT_AMOUNT);
            await energyCreditTrading.connect(producer1).transferCredits(consumer1.address, 50);
        });

        it('Should allow credit transfers between users', async function () {
            await expect(energyCreditTrading.connect(consumer1).transferCredits(consumer2.address, 25))
                .to.emit(energyCreditTrading, "CreditsTransferred")
                .withArgs(consumer1.address, consumer2.address, 25);
            
            expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(25);
            expect(await energyCreditTrading.creditBalances(consumer2.address)).to.equal(25);
        });

        it('Should reject transfers with insufficient balance', async function () {
            await expect(energyCreditTrading.connect(consumer1).transferCredits(consumer2.address, 100))
                .to.be.revertedWith("Insufficient credit balance");
        });

        it('Should allow credit redemption (burning)', async function () {
            const redeemAmount = 20;
            
            await expect(energyCreditTrading.connect(consumer1).redeemCredits(redeemAmount))
                .to.emit(energyCreditTrading, "CreditsRedeemed")
                .withArgs(consumer1.address, redeemAmount);
            
            expect(await energyCreditTrading.creditBalances(consumer1.address)).to.equal(30);
            expect(await energyCreditTrading.totalRedeemed()).to.equal(redeemAmount);
        });
    });

    describe('Market Summary', function () {
        it('Should return correct market summary', async function () {
            const [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
            
            expect(price).to.equal(INITIAL_PRICE);
            expect(supply).to.equal(0);
            expect(redeemed).to.equal(0);
        });

        it('Should update market summary after operations', async function () {
            // Setup some market activity
            await energyCreditTrading.connect(admin).registerProducer(producer1.address);
            await energyCreditTrading.connect(producer1).mintCredits(100);
            await energyCreditTrading.connect(consumer1).buyCredits(50, { value: INITIAL_PRICE.mul(50) });
            await energyCreditTrading.connect(consumer1).redeemCredits(10);

            const [price, supply, redeemed] = await energyCreditTrading.getMarketSummary();
            
            expect(supply).to.equal(100);
            expect(redeemed).to.equal(10);
        });
    });
});