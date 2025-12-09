const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DecentralizedSupplyChainTracker", function () {
  let tracker;
  let owner, manufacturer, distributor, retailer, unauthorizedUser;

  // 每次测试前都会运行这个部署过程
  beforeEach(async function () {
    // 获取测试账户（模拟钱包）
    [owner, manufacturer, distributor, retailer, unauthorizedUser] = await ethers.getSigners();

    // 部署合约
    const Tracker = await ethers.getContractFactory("DecentralizedSupplyChainTracker");
    tracker = await Tracker.deploy(manufacturer.address, distributor.address, retailer.address);
  });

  describe("Deployment", function () {
    it("Should set the correct participants", async function () {
      expect(await tracker.manufacturer()).to.equal(manufacturer.address);
      expect(await tracker.distributor()).to.equal(distributor.address);
      expect(await tracker.retailer()).to.equal(retailer.address);
    });

    it("Should fail if any address is zero", async function () {
        const Tracker = await ethers.getContractFactory("DecentralizedSupplyChainTracker");
        await expect(Tracker.deploy(ethers.ZeroAddress, distributor.address, retailer.address))
          .to.be.revertedWith("Manufacturer address cannot be zero");
    });
  });

  describe("Status Updates", function () {
    it("Should allow manufacturer to update status", async function () {
      // 模拟 manufacturer 调用
      await tracker.connect(manufacturer).updateStatus("Packaged");
      
      const history = await tracker.getHistory();
      expect(history.length).to.equal(1);
      expect(history[0]).to.equal("Packaged");
    });

    it("Should emit events correctly", async function () {
      await expect(tracker.connect(distributor).updateStatus("Shipped"))
        .to.emit(tracker, "StatusUpdated")
        .withArgs(distributor.address, await time(), "Shipped");
    });

    it("Should fail if unauthorized user tries to update", async function () {
      await expect(tracker.connect(unauthorizedUser).updateStatus("Hacked"))
        .to.be.revertedWith("DecentralizedSupplyChainTracker: Caller is not authorized");
    });

    it("Should fail if status is empty", async function () {
        await expect(tracker.connect(retailer).updateStatus(""))
          .to.be.revertedWith("Status cannot be empty");
      });
  });

  describe("Rewards System", function () {
    it("Should distribute rewards correctly", async function () {
      // 初始余额为 0
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(0);

      // 更新一次，奖励 100
      await tracker.connect(manufacturer).updateStatus("Created");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(100);

      // 再更新一次，奖励累加到 200
      await tracker.connect(manufacturer).updateStatus("Ready");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(200);
    });
  });
});

// 辅助函数：获取大概的时间戳（用于事件匹配，此处简化处理，实际可忽略精确时间匹配）
async function time() {
    // 实际测试中通常使用 anyValue 或忽略时间戳检查，这里仅作示意
    return (await ethers.provider.getBlock('latest')).timestamp; 
}
