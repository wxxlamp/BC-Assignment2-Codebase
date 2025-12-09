const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainTracker", function () {
  let SupplyChainTracker;
  let tracker;
  let manufacturer, distributor, retailer, unauthorized;

  beforeEach(async function () {
    [manufacturer, distributor, retailer, unauthorized] = await ethers.getSigners();

    SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    tracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
  });

  // 单元测试
  describe("部署和初始化", function () {
    it("应该正确设置制造商、分销商和零售商地址", async function () {
      expect(await tracker.manufacturer()).to.equal(manufacturer.address);
      expect(await tracker.distributor()).to.equal(distributor.address);
      expect(await tracker.retailer()).to.equal(retailer.address);
    });

    it("应该拒绝无效地址", async function () {
      await expect(
        SupplyChainTracker.deploy(
          ethers.ZeroAddress,
          distributor.address,
          retailer.address
        )
      ).to.be.revertedWith("Invalid address.");
    });

    it("应该拒绝重复地址", async function () {
      await expect(
        SupplyChainTracker.deploy(
          manufacturer.address,
          manufacturer.address,
          retailer.address
        )
      ).to.be.revertedWith("Addresses must be unique.");
    });
  });

  describe("状态更新功能", function () {
    it("应该允许参与者更新状态", async function () {
      await expect(tracker.connect(manufacturer).updateStatus("Manufactured"))
        .to.emit(tracker, "StatusUpdated");
      
      await expect(tracker.connect(distributor).updateStatus("Packaged"))
        .to.emit(tracker, "StatusUpdated");
      
      await expect(tracker.connect(retailer).updateStatus("Dispatched"))
        .to.emit(tracker, "StatusUpdated");
    });

    it("应该拒绝非参与者更新状态", async function () {
      await expect(
        tracker.connect(unauthorized).updateStatus("Manufactured")
      ).to.be.revertedWith("Only manufacturer, distributor or retailer can update status");
    });

    it("应该拒绝无效状态", async function () {
      await expect(
        tracker.connect(manufacturer).updateStatus("Invalid Status")
      ).to.be.revertedWith("Invalid status: must be one of the predefined statuses");
    });

    it("应该拒绝空状态", async function () {
      await expect(
        tracker.connect(manufacturer).updateStatus("")
      ).to.be.revertedWith("Status cannot be empty");
    });

    it("应该拒绝过长状态", async function () {
      const longStatus = "a".repeat(257);
      await expect(
        tracker.connect(manufacturer).updateStatus(longStatus)
      ).to.be.revertedWith("Status too long");
    });

    it("状态应该是大小写敏感的", async function () {
      await expect(
        tracker.connect(manufacturer).updateStatus("manufactured")
      ).to.be.revertedWith("Invalid status: must be one of the predefined statuses");
    });
  });

  describe("奖励分配功能", function () {
    it("应该正确分配奖励给参与者", async function () {
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(0);

      await tracker.connect(manufacturer).updateStatus("Manufactured");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(20);

      await tracker.connect(distributor).updateStatus("Packaged");
      await tracker.connect(distributor).updateStatus("Dispatched");
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(40);
    });

    it("应该拒绝查询零地址的奖励余额", async function () {
      await expect(
        tracker.getRewardBalance(ethers.ZeroAddress)
      ).to.be.revertedWith("Participant address cannot be zero");
    });
  });

  describe("历史记录功能", function () {
    it("应该正确记录状态历史", async function () {
      await tracker.connect(manufacturer).updateStatus("Manufactured");
      await tracker.connect(distributor).updateStatus("Packaged");

      const history = await tracker.getHistory();
      expect(history.length).to.equal(2);
      expect(history[0]).to.equal("Manufactured");
      expect(history[1]).to.equal("Packaged");
    });

    it("应该返回完整的状态历史", async function () {
      const statuses = ["Manufactured", "Packaged", "Dispatched", "In Transit", "Delivered", "On Shelves"];
      
      for (const status of statuses) {
        await tracker.connect(manufacturer).updateStatus(status);
      }

      const history = await tracker.getHistory();
      expect(history.length).to.equal(statuses.length);
      
      for (let i = 0; i < statuses.length; i++) {
        expect(history[i]).to.equal(statuses[i]);
      }
    });
  });

  describe("事件发射", function () {
    it("应该在状态更新时发射事件", async function () {
      await expect(tracker.connect(manufacturer).updateStatus("Manufactured"))
        .to.emit(tracker, "StatusUpdated")
        .withArgs(manufacturer.address, "Manufactured", (timestamp) => {
          return typeof timestamp === 'bigint' && timestamp > 0;
        }, 20);
    });
  });

  describe("常量访问", function () {
    it("应该返回正确的奖励金额", async function () {
      expect(await tracker.REWARD_AMOUNT()).to.equal(20);
    });
  });

  // 集成测试
  describe("完整供应链流程集成测试", function () {
    it("应该完成完整的供应链流程", async function () {
      // 1. 制造商创建产品
      await tracker.connect(manufacturer).updateStatus("Manufactured");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(20);

      // 2. 分销商包装产品
      await tracker.connect(distributor).updateStatus("Packaged");
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(20);

      // 3. 分销商发货
      await tracker.connect(distributor).updateStatus("Dispatched");
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(40);

      // 4. 运输中
      await tracker.connect(distributor).updateStatus("In Transit");
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(60);

      // 5. 零售商收货
      await tracker.connect(retailer).updateStatus("Delivered");
      expect(await tracker.getRewardBalance(retailer.address)).to.equal(20);

      // 6. 零售商上架
      await tracker.connect(retailer).updateStatus("On Shelves");
      expect(await tracker.getRewardBalance(retailer.address)).to.equal(40);

      // 验证最终状态
      const history = await tracker.getHistory();
      expect(history.length).to.equal(6);
      expect(history[5]).to.equal("On Shelves");

      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(20);
      expect(await tracker.getRewardBalance(distributor.address)).to.equal(60);
      expect(await tracker.getRewardBalance(retailer.address)).to.equal(40);
    });
  });

  describe("同一参与者的多次更新", function () {
    it("应该允许同一参与者多次更新状态", async function () {
      await tracker.connect(manufacturer).updateStatus("Manufactured");
      await tracker.connect(manufacturer).updateStatus("Packaged");
      await tracker.connect(manufacturer).updateStatus("Dispatched");

      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(60);
      
      const history = await tracker.getHistory();
      expect(history.length).to.equal(3);
    });
  });

  // "先失败后修复"的测试跟踪
  describe("多个合约实例的隔离测试 - 先失败后修复案例", function () {
    it("应该确保多个合约实例之间的奖励余额正确隔离", async function () {
      // 创建第一个供应链实例
      const tracker1 = await SupplyChainTracker.deploy(
        manufacturer.address,
        distributor.address,
        retailer.address
      );

      // 创建第二个供应链实例
      const tracker2 = await SupplyChainTracker.deploy(
        unauthorized.address,
        distributor.address,
        retailer.address
      );

      // 在第一个合约中更新状态
      await tracker1.connect(manufacturer).updateStatus("Manufactured");

      // 在第二个合约中更新状态
      await tracker2.connect(unauthorized).updateStatus("Manufactured");

      // 验证两个合约的奖励余额是独立的
      const balance1 = await tracker1.getRewardBalance(manufacturer.address);
      const balance2 = await tracker2.getRewardBalance(unauthorized.address);

      expect(balance1).to.equal(20, "Tracker1 应该包含奖励余额 20");
      expect(balance2).to.equal(20, "Tracker2 应该包含奖励余额 20");

      // 验证第一个合约的参与者不能在第二个合约中获得奖励
      const unauthorizedBalance = await tracker2.getRewardBalance(manufacturer.address);
      expect(unauthorizedBalance).to.equal(0, "Tracker1 的地址在 Tracker2 中应该有 0 余额");
    });
  });

  describe("状态历史隔离测试 - 先失败后修复案例", function () {
    it("应该确保多个合约实例之间的状态历史正确隔离", async function () {
      // 创建两个独立的合约实例
      const tracker1 = await SupplyChainTracker.deploy(
        manufacturer.address,
        distributor.address,
        retailer.address
      );

      const tracker2 = await SupplyChainTracker.deploy(
        unauthorized.address,
        distributor.address,
        retailer.address
      );

      // 在两个合约中添加不同的状态
      await tracker1.connect(manufacturer).updateStatus("Manufactured");
      await tracker2.connect(unauthorized).updateStatus("Packaged");

      // 获取两个合约的历史记录
      const history1 = await tracker1.getHistory();
      const history2 = await tracker2.getHistory();

      // 验证历史记录是独立的
      expect(history1.length).to.equal(1);
      expect(history2.length).to.equal(1);
      expect(history1[0]).to.equal("Manufactured");
      expect(history2[0]).to.equal("Packaged");
    });
  });

  describe("所有有效状态测试", function () {
    it("应该接受所有预定义的有效状态", async function () {
      const validStatuses = [
        "Manufactured",
        "Packaged",
        "Dispatched",
        "In Transit",
        "Delivered",
        "On Shelves"
      ];

      for (const status of validStatuses) {
        await tracker.connect(manufacturer).updateStatus(status);
      }

      const history = await tracker.getHistory();
      expect(history.length).to.equal(validStatuses.length);
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(120);
    });
  });
});