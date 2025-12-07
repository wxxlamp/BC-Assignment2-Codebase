const { expect } = require('chai');
const { ethers } = require('hardhat');

describe('SupplyChainTracker Contract Tests', function () {
    let supplyChainTracker;
    let owner, manufacturer, distributor, retailer, unauthorizedUser;
    
    const REWARD_AMOUNT = ethers.utils.parseEther("1.0"); // 1e18 wei

    beforeEach(async function () {
        // Get signers for different roles
        [owner, manufacturer, distributor, retailer, unauthorizedUser] = await ethers.getSigners();
        
        // Deploy the contract
        const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
        supplyChainTracker = await SupplyChainTracker.deploy(
            manufacturer.address,
            distributor.address,
            retailer.address
        );
        await supplyChainTracker.deployed();
    });

    describe('Contract Deployment', function () {
        it('Should set the correct authorized addresses', async function () {
            expect(await supplyChainTracker.isAuthorized(manufacturer.address)).to.be.true;
            expect(await supplyChainTracker.isAuthorized(distributor.address)).to.be.true;
            expect(await supplyChainTracker.isAuthorized(retailer.address)).to.be.true;
        });

        it('Should not authorize non-specified addresses', async function () {
            expect(await supplyChainTracker.isAuthorized(owner.address)).to.be.false;
            expect(await supplyChainTracker.isAuthorized(unauthorizedUser.address)).to.be.false;
        });
    });

    describe('Status Update Functionality', function () {
        it('Should allow manufacturer to update status', async function () {
            await expect(supplyChainTracker.connect(manufacturer).updateStatus("Product Manufactured"))
                .to.emit(supplyChainTracker, "StatusUpdated")
                .withArgs(manufacturer.address, "Product Manufactured", expect.any(Number));
        });

        it('Should allow distributor to update status', async function () {
            await expect(supplyChainTracker.connect(distributor).updateStatus("In Transit"))
                .to.emit(supplyChainTracker, "StatusUpdated");
        });

        it('Should allow retailer to update status', async function () {
            await expect(supplyChainTracker.connect(retailer).updateStatus("Delivered to Store"))
                .to.emit(supplyChainTracker, "StatusUpdated");
        });

        it('Should reject status updates from unauthorized addresses', async function () {
            await expect(supplyChainTracker.connect(unauthorizedUser).updateStatus("Unauthorized Update"))
                .to.be.revertedWith("Not authorized");
        });

        it('Should maintain complete history of status updates', async function () {
            // Perform multiple status updates
            await supplyChainTracker.connect(manufacturer).updateStatus("Raw Materials Received");
            await supplyChainTracker.connect(distributor).updateStatus("Shipped to Warehouse");
            await supplyChainTracker.connect(retailer).updateStatus("Available for Sale");

            // Check history
            const history = await supplyChainTracker.getHistory();
            expect(history).to.have.lengthOf(3);
            expect(history[0]).to.equal("Raw Materials Received");
            expect(history[1]).to.equal("Shipped to Warehouse");
            expect(history[2]).to.equal("Available for Sale");
        });
    });

    describe('Reward Mechanism', function () {
        it('Should award tokens for valid status updates', async function () {
            const initialBalance = await supplyChainTracker.getRewardBalance(manufacturer.address);
            
            await supplyChainTracker.connect(manufacturer).updateStatus("Quality Check Passed");
            
            const finalBalance = await supplyChainTracker.getRewardBalance(manufacturer.address);
            expect(finalBalance).to.equal(initialBalance.add(REWARD_AMOUNT));
        });

        it('Should track rewards separately for each participant', async function () {
            // Manufacturer updates
            await supplyChainTracker.connect(manufacturer).updateStatus("Manufactured");
            const manufacturerBalance = await supplyChainTracker.getRewardBalance(manufacturer.address);
            
            // Distributor updates
            await supplyChainTracker.connect(distributor).updateStatus("Packaged");
            const distributorBalance = await supplyChainTracker.getRewardBalance(distributor.address);
            
            // Retailer updates
            await supplyChainTracker.connect(retailer).updateStatus("Received");
            const retailerBalance = await supplyChainTracker.getRewardBalance(retailer.address);

            expect(manufacturerBalance).to.equal(REWARD_AMOUNT);
            expect(distributorBalance).to.equal(REWARD_AMOUNT);
            expect(retailerBalance).to.equal(REWARD_AMOUNT);
        });
    });

    describe('View Functions', function () {
        beforeEach(async function () {
            // Setup some initial data
            await supplyChainTracker.connect(manufacturer).updateStatus("Production Started");
            await supplyChainTracker.connect(distributor).updateStatus("In Transit");
        });

        it('Should return complete history via getHistory()', async function () {
            const history = await supplyChainTracker.getHistory();
            expect(history).to.have.lengthOf(2);
            expect(history[0]).to.equal("Production Started");
            expect(history[1]).to.equal("In Transit");
        });

        it('Should return correct reward balance via getRewardBalance()', async function () {
            const balance = await supplyChainTracker.getRewardBalance(manufacturer.address);
            expect(balance).to.equal(REWARD_AMOUNT);
        });
    });
});