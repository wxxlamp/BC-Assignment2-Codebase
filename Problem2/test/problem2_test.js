const { expect } = require("chai");

describe("Problem2 – NFT Reputation Platform", function () {
    let nft, manager, token, owner, alice;

    beforeEach(async () => {
        [owner, alice] = await ethers.getSigners();

        const FanToken = await ethers.getContractFactory("FanToken");
        token = await FanToken.deploy();

        const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
        nft = await InfluencerNFT.deploy();

        const ReputationManager = await ethers.getContractFactory("ReputationManager");
        manager = await ReputationManager.deploy(await nft.getAddress());

        // Transfer management authority to ReputationManager
        await nft.transferOwnership(await manager.getAddress());
    });

    it("should register a creator and update influence score", async () => {
        await nft.connect(alice).registerCreator("Alice", "Art", "ipfs://avatar");
        expect(await nft.balanceOf(alice.address)).to.equal(1);

        await manager.updateScore(alice.address, 600);
        const tier = await nft.tiers(alice.address);
        expect(tier).to.equal("Silver");
    });

    it("should emit InfluenceUpdated event", async () => {
        await nft.connect(alice).registerCreator("Alice", "Art", "ipfs://avatar");
        await expect(manager.updateScore(alice.address, 1200))
            .to.emit(nft, "InfluenceUpdated")
            .withArgs(alice.address, 1200, "Gold");
    });
});
