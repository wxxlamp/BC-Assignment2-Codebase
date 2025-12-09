// test/DecentralizedSupplyChainTracker.test.js
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DecentralizedSupplyChainTracker", function () {
  let tracker;
  let owner, manufacturer, distributor, retailer, unauthorized;

  beforeEach(async function () {
    [owner, manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();

    const Tracker = await ethers.getContractFactory("DecentralizedSupplyChainTracker");
    tracker = await Tracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    // Hardhat 3+ 不需要 .deployed()
  });

  describe("Deployment", function () {
    it("Should set correct roles for participants", async function () {
      // 注意：这里我们按你合约的实际行为来断言
      // 如果你的 getRole 对未注册地址返回 0，则 expect(...).to.equal(0)
      // 但通常应该返回一个 "NONE" 值（如 3）。我们先按通用逻辑写，若失败再调整
      const manuRole = await tracker.getRole(manufacturer.address);
      const distRole = await tracker.getRole(distributor.address);
      const retaRole = await tracker.getRole(retailer.address);
      const ownerRole = await tracker.getRole(owner.address);

      console.log("Roles:", { manuRole: manuRole.toString(), distRole: distRole.toString(), retaRole: retaRole.toString(), ownerRole: ownerRole.toString() });

      // 假设你的合约定义了：
      // MANUFACTURER = 0, DISTRIBUTOR = 1, RETAILER = 2
      // 并且对未知地址返回 0 或其他值
      expect(manuRole).to.equal(0);
      expect(distRole).to.equal(1);
      expect(retaRole).to.equal(2);
      // 如果你的合约对非角色地址返回 0，则下面这行会失败 → 这就是你要暴露的问题！
      expect(ownerRole).to.equal(3); // 如果失败，说明合约没实现 NONE=3
    });

    it("Should revert if manufacturer is zero address", async function () {
      const Tracker = await ethers.getContractFactory("DecentralizedSupplyChainTracker");
      // 使用 ethers.ZeroAddress（Hardhat + ethers v6）
      await expect(
        Tracker.deploy(ethers.ZeroAddress, distributor.address, retailer.address)
      ).to.be.reverted; // 先不指定具体消息，避免因消息不匹配而误判
    });
  });

  describe("updateStatus", function () {
    it("Should allow authorized roles to update status and earn rewards", async function () {
      await tracker.connect(manufacturer).updateStatus("Produced");
      await tracker.connect(distributor).updateStatus("Shipped");
      await tracker.connect(retailer).updateStatus("Delivered");

      const history = await tracker.getHistory();
      expect(history).to.include("Produced");
      expect(history).to.include("Shipped");
      expect(history).to.include("Delivered");

      // 检查奖励是否发放（假设每次 +100）
      const manuBal = await tracker.getRewardBalance(manufacturer.address);
      const distBal = await tracker.getRewardBalance(distributor.address);
      const retaBal = await tracker.getRewardBalance(retailer.address);

      expect(manuBal).to.equal(100);
      expect(distBal).to.equal(100);
      expect(retaBal).to.equal(100);
    });

    it("Should emit StatusUpdated and RewardIssued events", async function () {
      const tx = await tracker.connect(manufacturer).updateStatus("Packaged");
      const receipt = await tx.wait();

      // 手动检查事件，避免 withArgs 类型问题
      let statusEvent = false;
      let rewardEvent = false;

      for (const event of receipt.logs) {
        try {
          const parsed = tracker.interface.parseLog(event);
          if (parsed.name === "StatusUpdated") {
            expect(parsed.args.participant).to.equal(manufacturer.address);
            expect(parsed.args.status).to.equal("Packaged");
            expect(parsed.args.timestamp).to.be.greaterThan(0n);
            statusEvent = true;
          }
          if (parsed.name === "RewardIssued") {
            expect(parsed.args.participant).to.equal(manufacturer.address);
            expect(parsed.args.amount).to.equal(100n);
            rewardEvent = true;
          }
        } catch (e) {
          // Not our event, skip
        }
      }

      expect(statusEvent).to.be.true;
      expect(rewardEvent).to.be.true;
    });

    it("Should revert if caller is not authorized", async function () {
      await expect(
        tracker.connect(unauthorized).updateStatus("Fake")
      ).to.be.reverted; // 先不指定消息，看是否真的 revert
    });

    it("Should revert if status is empty string", async function () {
      await expect(
        tracker.connect(manufacturer).updateStatus("")
      ).to.be.reverted; // 同上
    });
  });

  describe("getRewardBalance", function () {
    it("Should return 0 for non-participants", async function () {
      const bal = await tracker.getRewardBalance(owner.address);
      expect(bal).to.equal(0);
    });

    it("Should revert if participant address is zero", async function () {
      await expect(
        tracker.getRewardBalance(ethers.ZeroAddress)
      ).to.be.reverted;
    });
  });
});