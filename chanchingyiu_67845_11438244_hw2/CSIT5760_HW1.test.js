// JavaScript test file for Remix IDE (Chai + Mocha)
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe('SupplyChainTracker Integration Tests', function () {
    let supplyChain;
    let manufacturer, distributor, retailer, unauthorized;

    before(async function () {
        [manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();

        const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
        supplyChain = await SupplyChainTracker.deploy(
            manufacturer.address,
            distributor.address,
            retailer.address
        );
        await supplyChain.deployed();
    });

    // Integration Test 1: Full workflow test
    it("Should complete full supply chain workflow", async function () {
        // Manufacturer updates
        await supplyChain.connect(manufacturer).updateStatus("Raw materials received");
        expect(await supplyChain.getRewardBalance(manufacturer.address)).to.equal(10);

        // Distributor updates
        await supplyChain.connect(distributor).updateStatus("Goods received from manufacturer");
        expect(await supplyChain.getRewardBalance(distributor.address)).to.equal(10);

        // Retailer updates
        await supplyChain.connect(retailer).updateStatus("Goods received from distributor");
        expect(await supplyChain.getRewardBalance(retailer.address)).to.equal(10);

        // Verify history
        const history = await supplyChain.getHistory();
        expect(history).to.have.lengthOf(3);
        expect(history[0]).to.equal("Raw materials received");
        expect(history[1]).to.equal("Goods received from manufacturer");
        expect(history[2]).to.equal("Goods received from distributor");
    });

    // Integration Test 2: Multiple updates from same participant
    it("Should handle multiple updates from same participant", async function () {
        await supplyChain.connect(manufacturer).updateStatus("Update 1");
        await supplyChain.connect(manufacturer).updateStatus("Update 2");
        await supplyChain.connect(manufacturer).updateStatus("Update 3");

        expect(await supplyChain.getRewardBalance(manufacturer.address)).to.equal(40); // 10 + 30
        const history = await supplyChain.getHistory();
        expect(history).to.have.lengthOf(6); // 3 + 3
    });

    // Integration Test 3: Unauthorized access
    it("Should reject unauthorized access", async function () {
        let errorThrown = false;
        try {
            await supplyChain.connect(unauthorized).updateStatus("Unauthorized update");
        } catch (error) {
            errorThrown = true;
        }
        expect(errorThrown).to.be.true;
        
        // Verify no changes
        expect(await supplyChain.getRewardBalance(unauthorized.address)).to.equal(0);
        const history = await supplyChain.getHistory();
        expect(history).to.have.lengthOf(6);
    });

    // Integration Test 4: Reward balance queries
    it("Should correctly return reward balances", async function () {
        const manBalance = await supplyChain.getRewardBalance(manufacturer.address);
        const disBalance = await supplyChain.getRewardBalance(distributor.address);
        const retBalance = await supplyChain.getRewardBalance(retailer.address);
        const unaBalance = await supplyChain.getRewardBalance(unauthorized.address);

        expect(manBalance).to.equal(40);
        expect(disBalance).to.equal(10);
        expect(retBalance).to.equal(10);
        expect(unaBalance).to.equal(0);
    });

    // Integration Test 5: Event emission
    it("Should emit correct events", async function () {
        await expect(supplyChain.connect(manufacturer).updateStatus("Event test"))
            .to.emit(supplyChain, "StatusUpdated")
            .withArgs(manufacturer.address, "Event test")
            .and.to.emit(supplyChain, "RewardEarned")
            .withArgs(manufacturer.address, 10);
    });
});