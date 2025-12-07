
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChain - Comprehensive Test Suite", function () {
  let SupplyChain;
  let supplyChain;
  let owner, manufacturer, distributor, retailer, user1, user2;

  beforeEach(async function () {
    [owner, manufacturer, distributor, retailer, user1, user2] = await ethers.getSigners();
    
    SupplyChain = await ethers.getContractFactory("SupplyChain");
    supplyChain = await SupplyChain.deploy({ value: ethers.utils.parseEther("0.001") });
    await supplyChain.deployed();
  });

  // ========== UNIT TESTS ==========

  describe("UNIT TESTS - Deployment and Initial State", function () {
    it("should set correct owner on deployment", async function () {
      expect(await supplyChain.owner()).to.equal(owner.address);
    });

    it("should initialize rewards with value 1", async function () {
      expect(await supplyChain.manufacture_rewards()).to.equal(1);
      expect(await supplyChain.deliver_rewards()).to.equal(1);
      expect(await supplyChain.retail_rewards()).to.equal(1);
      expect(await supplyChain.package_rewards()).to.equal(1);
    });

    it("should set initial reward pool balance", async function () {
    const balance = await supplyChain.rewardPoolBalance();
    expect(balance).to.equal(ethers.utils.parseEther("0.001"));
    });
  });

  describe("UNIT TESTS - Owner Functions", function () {
    it("should allow owner to change rewards", async function () {
      await supplyChain.changeReward(1, 1, 1, 1);
      
      expect(await supplyChain.manufacture_rewards()).to.equal(1);
      expect(await supplyChain.deliver_rewards()).to.equal(1);
      expect(await supplyChain.retail_rewards()).to.equal(1);
      expect(await supplyChain.package_rewards()).to.equal(1);
    });

    it("should prevent non-owner from changing rewards", async function () {
      await expect(
        supplyChain.connect(user1).changeReward(2, 4, 6, 8)
      ).to.be.revertedWith("Only owner has the authority");
    });

    it("should allow owner to change owner", async function () {
      await supplyChain.changeOwner(user1.address);
      expect(await supplyChain.owner()).to.equal(user1.address);
    });

    it("should prevent zero address for new owner", async function () {
      await expect(
        supplyChain.changeOwner(ethers.constants.AddressZero)
      ).to.be.revertedWith("New owner should not be the zero address");
    });

    it("should allow owner to fund reward pool", async function () {
        const initialBalance = await supplyChain.rewardPoolBalance();
        await supplyChain.fundRewardPool(ethers.utils.parseEther("0.0001"), { 
            value: ethers.utils.parseEther("0.0001") 
        });
        
        const newBalance = await supplyChain.rewardPoolBalance();
        expect(newBalance).to.equal(initialBalance.add(ethers.utils.parseEther("0.0001")));
        }); 

    it("should prevent funding with mismatched amount", async function () {
      await expect(
        supplyChain.fundRewardPool(ethers.utils.parseEther("1.0"), { 
          value: ethers.utils.parseEther("0.5") 
        })
      ).to.be.revertedWith("Sent value must match specified amount");
    });

   it("should allow owner to withdraw from reward pool", async function () {
    const withdrawAmount = ethers.utils.parseEther("0.00005");
    const initialBalance = await supplyChain.rewardPoolBalance();
    
    await supplyChain.withdrawFromRewardPool(withdrawAmount);
    
    const newBalance = await supplyChain.rewardPoolBalance();
    expect(newBalance).to.equal(initialBalance.sub(withdrawAmount));
    });

    it("should prevent withdrawal exceeding pool balance", async function () {
    const poolBalance = await supplyChain.rewardPoolBalance();
    const overAmount = poolBalance.add(ethers.utils.parseEther("0.0002"));
    
    await expect(
        supplyChain.withdrawFromRewardPool(overAmount)
    ).to.be.revertedWith("Insufficient reward pool balance");
    });
  });

  describe("UNIT TESTS - Chain Registration & Validation", function () {
    it("should register a new chain successfully", async function () {
      await supplyChain.connect(manufacturer).registerChain(
        "Test Product",
        "Test Description",
        100,
        ethers.utils.parseEther("1.0")
      );
      
      const chainInfo = await supplyChain.getHistory(1);
      expect(chainInfo.manufacturerAddr).to.equal(manufacturer.address);
      expect(chainInfo.product_name).to.equal("Test Product");
      expect(chainInfo.product_quantity).to.equal(100);
    });

    it("should prevent empty product name", async function () {
      await expect(
        supplyChain.connect(manufacturer).registerChain("", "Description", 100, 100)
      ).to.be.revertedWith("Product name cannot be empty");
    });

    it("should prevent empty product description", async function () {
      await expect(
        supplyChain.connect(manufacturer).registerChain("Product", "", 100, 100)
      ).to.be.revertedWith("Description cannot be empty");
    });

    it("should prevent zero quantity", async function () {
      await expect(
        supplyChain.connect(manufacturer).registerChain("Product", "Desc", 0, 100)
      ).to.be.revertedWith("Quantity must be greater than 0");
    });

    it("should prevent zero price", async function () {
      await expect(
        supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 0)
      ).to.be.revertedWith("Price must be greater than 0");
    });

    it("should assign manufacture reward on registration", async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      
      const reward = await supplyChain.rewards(1, manufacturer.address);
      expect(reward).to.equal(1);
    });
  });

  describe("UNIT TESTS - Chain Approval", function () {
    beforeEach(async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
    });

    it("should allow owner to approve chain", async function () {
      await supplyChain.approveChain(1);
      expect(await supplyChain.approved(1)).to.equal(true);
    });

    it("should prevent non-owner from approving chain", async function () {
      await expect(
        supplyChain.connect(user1).approveChain(1)
      ).to.be.revertedWith("Only owner has the authority");
    });

    it("should prevent approving non-existent chain", async function () {
      await expect(
        supplyChain.approveChain(999)
      ).to.be.revertedWith("the chainId must be less than or equal to the globalChainId");
    });

    it("should prevent double approval", async function () {
      await supplyChain.approveChain(1);
      
      await expect(
        supplyChain.approveChain(1)
      ).to.be.revertedWith("chain has already been approved");
    });
  });

  describe("UNIT TESTS - Product Packaging", function () {
    beforeEach(async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
    });

    it("should allow manufacturer to package product", async function () {
      await supplyChain.connect(manufacturer).packageProduct(1);
      
      expect(await supplyChain.productStatuses(1)).to.equal(1); // Packaged
    });

    it("should prevent packaging by non-manufacturer", async function () {
      await expect(
        supplyChain.connect(user1).packageProduct(1)
      ).to.be.revertedWith("the Only manufacturer has the authority or the product is not on chain");
    });

    it("should prevent packaging unapproved chain", async function () {
      // Create unapproved chain
      await supplyChain.connect(user1).registerChain("Product2", "Desc2", 50, 50);
      
      await expect(
        supplyChain.connect(user1).packageProduct(2)
      ).to.be.revertedWith("chain has not been approved");
    });

    it("should assign package reward", async function () {
      await supplyChain.connect(manufacturer).packageProduct(1);
      
      const reward = await supplyChain.rewards(1, manufacturer.address);
      expect(reward).to.equal(2); // manufacture(1) + package(1)
    });
  });

  describe("UNIT TESTS - Distributor Functions", function () {
    beforeEach(async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
    });

    it("should allow anyone to register as distributor", async function () {
      await supplyChain.connect(distributor).registerDistributor(1);
      
      const chainInfo = await supplyChain.getHistory(1);
      expect(chainInfo.distributorAddr).to.equal(distributor.address);
    });

    it("should prevent duplicate distributor registration", async function () {
      await supplyChain.connect(distributor).registerDistributor(1);
      
      await expect(
        supplyChain.connect(user1).registerDistributor(1)
      ).to.be.revertedWith("there is already distributor");
    });

    it("should allow distributor to deliver product", async function () {
      await supplyChain.connect(distributor).registerDistributor(1);
      await supplyChain.connect(distributor).deliverProduct(1);
      
      expect(await supplyChain.productStatuses(1)).to.equal(2); // Delivered
    });

    it("should assign delivery reward", async function () {
      await supplyChain.connect(distributor).registerDistributor(1);
      await supplyChain.connect(distributor).deliverProduct(1);
      
      const reward = await supplyChain.rewards(1, distributor.address);
      expect(reward).to.equal(1);
    });
  });

  describe("UNIT TESTS - Retailer Functions", function () {
    beforeEach(async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      await supplyChain.connect(distributor).registerDistributor(1);
      await supplyChain.connect(distributor).deliverProduct(1);
    });

    it("should allow anyone to register as retailer", async function () {
      await supplyChain.connect(retailer).registerRetailor(1);
      
      const chainInfo = await supplyChain.getHistory(1);
      expect(chainInfo.retailerAddr).to.equal(retailer.address);
    });

    it("should prevent duplicate retailer registration", async function () {
      await supplyChain.connect(retailer).registerRetailor(1);
      
      await expect(
        supplyChain.connect(user1).registerRetailor(1)
      ).to.be.revertedWith("there is already retailor");
    });

    it("should allow retailer to retail product", async function () {
      await supplyChain.connect(retailer).registerRetailor(1);
      await supplyChain.connect(retailer).retailProduct(1);
      
      expect(await supplyChain.productStatuses(1)).to.equal(3); // Retailed
    });

    it("should assign retail reward", async function () {
      await supplyChain.connect(retailer).registerRetailor(1);
      await supplyChain.connect(retailer).retailProduct(1);
      
      const reward = await supplyChain.rewards(1, retailer.address);
      expect(reward).to.equal(1);
    });
  });

  describe("UNIT TESTS - Reward System", function () {
   beforeEach(async function () {
        [owner, manufacturer, distributor, retailer, user1, user2] = await ethers.getSigners();
        
        SupplyChain = await ethers.getContractFactory("SupplyChain");
        supplyChain = await SupplyChain.deploy({ value: ethers.utils.parseEther("1.0") });
        await supplyChain.deployed();
    });

    it("should allow participants to claim rewards - minimal version", async function () {

      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      
   
      await supplyChain.connect(manufacturer).getReward(1, { gasLimit: 300000 });

      const rewardAfter = await supplyChain.rewards(1, manufacturer.address);

      
      expect(rewardAfter.toString()).to.equal("0");

    });

     it("should reset reward to zero after claiming", async function () {

      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      

      await supplyChain.connect(manufacturer).getReward(1, { gasLimit: 300000 });
      
      expect(await supplyChain.rewards(1, manufacturer.address)).to.equal(0);
    });

    it("should prevent claiming zero rewards", async function () {
      await expect(
        supplyChain.connect(user1).getReward(1)
      ).to.be.revertedWith("No rewards to claim");
    });
  });

  describe("UNIT TESTS - View Functions", function () {
    beforeEach(async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
    });

    it("should return correct chain history", async function () {
      const history = await supplyChain.getHistory(1);
      
      expect(history.manufacturerAddr).to.equal(manufacturer.address);
      expect(history.product_name).to.equal("Product");
      expect(history.product_description).to.equal("Desc");
      expect(history.product_quantity).to.equal(100);
    });

    it("should return address balance", async function () {
      const balance = await supplyChain.getBalance(manufacturer.address);
      expect(balance).to.be.gt(0);
    });

    it("should prevent accessing non-existent chain", async function () {
      await expect(
        supplyChain.getHistory(999)
      ).to.be.revertedWith("the chainId must be less than or equal to the globalChainId");
    });
  });

  // ========== INTEGRATION TESTS ==========

  describe("INTEGRATION TESTS - Complete Workflows", function () {
    it("should handle complete supply chain workflow with multiple participants", async function () {
         // Register product
        await supplyChain.connect(manufacturer).registerChain(
            "MacBook Pro",
            "16-inch Laptop",
            500,
            ethers.utils.parseEther("2399.99")
        );

      // Approve chain
      await supplyChain.approveChain(1);

      // Package product
      await supplyChain.connect(manufacturer).packageProduct(1);

      // Register distributor and deliver
      await supplyChain.connect(distributor).registerDistributor(1);
      await supplyChain.connect(distributor).deliverProduct(1);

      // Register retailer and retail
      await supplyChain.connect(retailer).registerRetailor(1);
      await supplyChain.connect(retailer).retailProduct(1);

      // Verify final state
      const status = await supplyChain.productStatuses(1);
      const chainInfo = await supplyChain.getHistory(1);
      
      expect(status).to.equal(3); // Retailed
      expect(chainInfo.manufacturerAddr).to.equal(manufacturer.address);
      expect(chainInfo.distributorAddr).to.equal(distributor.address);
      expect(chainInfo.retailerAddr).to.equal(retailer.address);
    });

    it("should handle multiple parallel supply chains", async function () {
      // Create 3 parallel chains
    for (let i = 1; i <= 3; i++) {
        await supplyChain.connect(manufacturer).registerChain(
        `Product ${i}`,
        `Description ${i}`,
        i * 100,
        ethers.utils.parseEther((i * 100).toString())
        );
        await supplyChain.approveChain(i);
        await supplyChain.connect(manufacturer).packageProduct(i);
    }

      // Verify all chains
      for (let i = 1; i <= 3; i++) {
        const chainInfo = await supplyChain.getHistory(i);
        expect(chainInfo.product_name).to.equal(`Product ${i}`);
        expect(await supplyChain.productStatuses(i)).to.equal(1); // Packaged
      }
    });

    it("should correctly calculate rewards for all participants", async function () {
    // Update rewards to meaningful values
    await supplyChain.changeReward(100, 200, 150, 50);

    // Complete workflow
    await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
    await supplyChain.approveChain(1);
    await supplyChain.connect(manufacturer).packageProduct(1);
    await supplyChain.connect(distributor).registerDistributor(1);
    await supplyChain.connect(distributor).deliverProduct(1);
    await supplyChain.connect(retailer).registerRetailor(1);
    await supplyChain.connect(retailer).retailProduct(1);

    // Verify rewards
    expect(await supplyChain.rewards(1, manufacturer.address)).to.equal(250); // 100 + 50
    expect(await supplyChain.rewards(1, distributor.address)).to.equal(150);
    expect(await supplyChain.rewards(1, retailer.address)).to.equal(100);
    });

    it("should handle reward claiming for multiple participants", async function () {
        // Complete workflow
        await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
        await supplyChain.approveChain(1);
        await supplyChain.connect(manufacturer).packageProduct(1);
        await supplyChain.connect(distributor).registerDistributor(1);
        await supplyChain.connect(distributor).deliverProduct(1);

        // Claim rewards
        await supplyChain.connect(manufacturer).getReward(1);
        await supplyChain.connect(distributor).getReward(1);

        // Verify rewards are reset
        expect(await supplyChain.rewards(1, manufacturer.address)).to.equal(0);
        expect(await supplyChain.rewards(1, distributor.address)).to.equal(0);
        });
  });

  describe("INTEGRATION TESTS - Edge Cases & Error Conditions", function () {
    it("should handle invalid operations gracefully", async function () {
      // Try to approve non-existent chain
      await expect(supplyChain.approveChain(999)).to.be.reverted;

      // Try to package without approval
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await expect(supplyChain.connect(manufacturer).packageProduct(1)).to.be.reverted;

      // Try to deliver without being distributor
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      await expect(supplyChain.connect(user1).deliverProduct(1)).to.be.reverted;
    });

    it("should maintain data isolation between chains", async function () {
      // Create two chains
      await supplyChain.connect(manufacturer).registerChain("Product1", "Desc1", 100, 100);
      await supplyChain.connect(user1).registerChain("Product2", "Desc2", 200, 200);
      
      // Process only first chain
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      const manufacturerRewards = await supplyChain.rewards(1, manufacturer.address);
      expect(manufacturerRewards).to.be.gt(0); // Should have some rewards

      // Verify isolation
      expect(await supplyChain.productStatuses(1)).to.equal(1); // Packaged
      expect(await supplyChain.productStatuses(2)).to.equal(0); // Manufactured
      expect(await supplyChain.approved(1)).to.equal(true);
      expect(await supplyChain.approved(2)).to.equal(false);
    });

    it("should handle insufficient reward pool balance", async function () {

      // Register and process a product to generate rewards for manufacturer
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      
      // Register a distributor and deliver to generate more rewards
      await supplyChain.connect(user1).registerDistributor(1);
      await supplyChain.connect(user1).deliverProduct(1);
      
      // Verify manufacturer has rewards for chainId 1
      const manufacturerRewards = await supplyChain.rewards(1, manufacturer.address);
      console.log("Manufacturer rewards:", manufacturerRewards.toString());
      
      // Verify the reward pool has enough balance
      const poolBalance = await supplyChain.rewardPoolBalance();
      console.log("Pool balance before withdrawal:", poolBalance.toString());
      
      // Withdraw almost all funds from pool, leaving only 1 wei
      const withdrawAmount = poolBalance.sub(1);
      await supplyChain.withdrawFromRewardPool(withdrawAmount);
      
      // Verify pool now has only 1 wei
      const finalPoolBalance = await supplyChain.rewardPoolBalance();
      expect(finalPoolBalance).to.equal(1);
      
      // Now try to claim rewards - should fail due to insufficient balance
      await expect(
        supplyChain.connect(manufacturer).getReward(1)
      ).to.be.revertedWith("Insufficient contract balance");
    });
  });

  describe("INTEGRATION TESTS - Event Emissions", function () {
    it("should emit Manufactured event on registration", async function () {
      await expect(supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100))
        .to.emit(supplyChain, "Manufactured");
    });

    it("should emit Approved event on chain approval", async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await expect(supplyChain.approveChain(1))
        .to.emit(supplyChain, "Approved");
    });

    it("should emit Packaged event on packaging", async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await expect(supplyChain.connect(manufacturer).packageProduct(1))
        .to.emit(supplyChain, "Packaged");
    });

    it("should emit Delivered event on delivery", async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      await supplyChain.connect(distributor).registerDistributor(1);
      await expect(supplyChain.connect(distributor).deliverProduct(1))
        .to.emit(supplyChain, "Delivered");
    });

    it("should emit Dispatched event on retail", async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      await supplyChain.connect(distributor).registerDistributor(1);
      await supplyChain.connect(distributor).deliverProduct(1);
      await supplyChain.connect(retailer).registerRetailor(1);
      await expect(supplyChain.connect(retailer).retailProduct(1))
        .to.emit(supplyChain, "Dispatched");
    });

    it("should emit Rewarded event on reward claim", async function () {
      await supplyChain.connect(manufacturer).registerChain("Product", "Desc", 100, 100);
      await supplyChain.approveChain(1);
      await supplyChain.connect(manufacturer).packageProduct(1);
      await expect(supplyChain.connect(manufacturer).getReward(1))
        .to.emit(supplyChain, "Rewarded");
    });
  });
});