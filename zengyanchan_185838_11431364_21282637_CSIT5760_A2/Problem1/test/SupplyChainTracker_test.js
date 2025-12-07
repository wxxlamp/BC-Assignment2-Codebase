const { expect } = require("chai");

describe("SupplyChainTracker", function () {
  it("should update status and track rewards for authorized roles", async function () {
    const [manu, dist, retail, outsider] = await ethers.getSigners();
    const SCT = await ethers.getContractFactory("SupplyChainTracker");
    const sct = await SCT.deploy(manu.address, dist.address, retail.address);
    await sct.waitForDeployment();

    // manufacturer updates
    await sct.connect(manu).updateStatus("Created batch #1");
    // distributor updates
    await sct.connect(dist).updateStatus("Distributed to warehouse");
    // retailer updates
    await sct.connect(retail).updateStatus("Stocked in store");

    const history = await sct.getHistory();
    expect(history.length).to.be.gte(3);
    expect(history[0]).to.contain("Created");

    const rewardManu = await sct.getRewardBalance(manu.address);
    const rewardDist = await sct.getRewardBalance(dist.address);
    const rewardRetail = await sct.getRewardBalance(retail.address);
    expect(rewardManu).to.be.gt(0);
    expect(rewardDist).to.be.gt(0);
    expect(rewardRetail).to.be.gt(0);

    // outsider should be rejected
    await expect(sct.connect(outsider).updateStatus("Fake entry")).to.be.reverted;
  });
});
