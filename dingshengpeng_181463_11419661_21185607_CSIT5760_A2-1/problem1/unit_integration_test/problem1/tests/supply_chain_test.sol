// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "remix_tests.sol"; 
import "../contracts/supply_chain.sol"; 
import "remix_accounts.sol";

contract SupplyChainTest {
    SupplyChain supplyChain;
    
    // addresses of each role
    address owner;
    address manufacturer;
    address distributor;
    address retailer;
    
    
    /// #value: 10 ether
    function beforeAll() public payable {

        //initial reward pool 
        Assert.equal(msg.value, 10, "wrong value");

        //before all set the role address
        owner = address(this); // 测试合约作为owner
        manufacturer = TestsAccounts.getAccount(0);
        distributor = TestsAccounts.getAccount(1);
        retailer = TestsAccounts.getAccount(2);
        
        //deploy supply chain and initialize pool value
        supplyChain = new SupplyChain{value: msg.value}();
    }
    
    // TEST1: test initialization 
    function testContractInitialization() public{
        // test address initialization
        Assert.equal(supplyChain.owner(), address(this), "Owner should be set correctly");
        Assert.equal(manufacturer, TestsAccounts.getAccount(0), "manufacturer should be set correctly");
        Assert.equal(distributor, TestsAccounts.getAccount(1), "distributor should be set correctly");
        Assert.equal(retailer, TestsAccounts.getAccount(2), "retailer should be set correctly");

        //test pool value initialization
        Assert.equal(supplyChain.rewardPoolBalance(), 10,"wrong pool value, should be 10");
        
    }
    
    // TEST2: test register chain -- not be approved yet
    function testRegisterChain() public {

        //register product on chain        
        supplyChain.registerChain(
            "Test Product",
            "Test Description",
            100,
            1 ether
        );
        
        uint256 chainId = 1; //the first chainId
        
        //get chain info
        (
            address mfgAddr,
            address distAddr,
            address retAddr,
            uint256 packDate,
            uint256 retailDate,
            uint256 deliverDate,
            uint256 quantity,
            string memory name,
            string memory description,
            uint256 mfgDate,
            uint256 price
        ) = supplyChain.getHistory(chainId);
        
        // test info of chain
        Assert.equal(mfgAddr, address(this), "Manufacturer address should match");
        Assert.equal(distAddr, address(0), "Manufacturer address should match");
        Assert.equal(retAddr, address(0), "Manufacturer address should match");
        Assert.equal(quantity, 100, "Product quantity should match");
        Assert.equal(price, 1 ether, "Product price should match");
        Assert.equal(name, "Test Product", "Product name should match");
        Assert.equal(description, "Test Description", "Product description should match");
        Assert.ok(mfgDate > 0, "Manufacture date should be set");
    }
    
    // TEST3: test admin approve chain -- after this, the chain is approved
    function testApproveChain() public {
        //preivious chainId
        uint256 chainId = 1;
        
        // admin approves
        supplyChain.approveChain(chainId);
        
        // check if approved by getting info from approved map
        bool isApproved = supplyChain.approved(chainId);
        Assert.ok(isApproved, "Chain should be approved");
    }
    
    // TEST4: manufacture package product after chain approved by admin
    function testPackageProduct() public {
        uint256 chainId = 1;
        
        // package product
        supplyChain.packageProduct(chainId);
        
        // check status after packaging
        SupplyChain.productStatus status = supplyChain.productStatuses(chainId);
        Assert.equal(uint(status), uint(SupplyChain.productStatus.Packaged), "Product status should be Packaged");
    }
    
    // TEST5: distributor register after packaging
    function testRegisterDistributor() public {
        uint256 chainId = 1;
        
        // someone comes and  register distributor
        supplyChain.registerDistributor(chainId);
        
        //check if successful
        (, address distAddr, , , , , , , , , ) = supplyChain.getHistory(chainId);
        Assert.equal(distAddr, address(this), "Distributor should be registered");
    }
    
    // TEST6: registered distributor deliver the products
    function testDeliverProduct() public {
        uint256 chainId = 1;
        
        // distributor delivers
        supplyChain.deliverProduct(chainId);
        
        // check the chain/product status after delivery
        SupplyChain.productStatus status = supplyChain.productStatuses(chainId);
        Assert.equal(uint(status), uint(SupplyChain.productStatus.Delivered), "Product status should be Delivered");
    }
    
    // TEST7: retailer registers after delivery
    function testRegisterRetailer() public {
        uint256 chainId = 1;
        
        // someone comes and register as a retailer
        supplyChain.registerRetailor(chainId);
        
        // check if successful
        (, , address retAddr, , , , , , , , ) = supplyChain.getHistory(chainId);
        Assert.equal(retAddr, address(this), "Retailer should be registered");
    }
    
    // TEST8: after retailer registers, the retailer retails product
    function testRetailProduct() public {
        uint256 chainId = 1;
        
        // retailer retails
        supplyChain.retailProduct(chainId);
        
        // check if the product is sold
        SupplyChain.productStatus status = supplyChain.productStatuses(chainId);
        Assert.equal(uint(status), uint(SupplyChain.productStatus.Retailed), "Product status should be Retailed");
    }
    

    //TEST the reward system

    //TEST9: admin can fund and withdraw reward value
    /// #value: 10000
    function testRewardPoolManagement() public payable {
        uint256 initialBalance = address(supplyChain).balance;
        uint256 initialBalance2 = supplyChain.rewardPoolBalance();
        Assert.equal(initialBalance,initialBalance2,"ether balance and the variable should be same");
        
        // fund the reward to the pool
        supplyChain.fundRewardPool{value: msg.value}(10000);
        
        // check if increased
        uint256 newBalance = address(supplyChain).balance;
        uint256 newBalance2 = supplyChain.rewardPoolBalance();
        Assert.equal(initialBalance,initialBalance2,"ether balance and the variable should be same");
        Assert.ok(newBalance > initialBalance, "Contract balance should increase after funding");
        
        // withdraw from the pool
        uint256 withdrawAmount = 2 wei;
        uint256 beforeWithdraw = address(this).balance;
        uint256 beforeWithdraw2 = supplyChain.rewardPoolBalance();

        supplyChain.withdrawFromRewardPool(withdrawAmount);

        uint256 afterWithdraw = address(this).balance;
        uint256 afterWithdraw2 = supplyChain.rewardPoolBalance();
        

        Assert.ok(beforeWithdraw2>afterWithdraw2, "Reward pool withdrawal executed");
    }
    
    // TEST10 workers claim rewards
    function testClaimRewards() public {
        uint256 chainId = 1;
        
        // 
        uint256 initialBalance = address(this).balance;
        
        // get reward
        supplyChain.getReward(chainId);
        
        //after claiming the remaining reward for the this worker on the specific chain should be 0
        uint256 remainingReward = supplyChain.rewards(chainId, address(this));
        Assert.equal(remainingReward, 0, "Rewards should be reset to zero after claiming");

        // for all the jobs are done by the address of test contract, after withdraw the balance should be 0
        uint256 remaining = supplyChain.rewardPoolBalance();
        
    }
    
    // TEST11: test changing rewards
    function testChangeRewards() public {
        uint256 newManufactureReward = 2;
        uint256 newPackageReward = 2;
        uint256 newDeliverReward = 2;
        uint256 newRetailReward = 2;
        
        // admin changes reward value
        supplyChain.changeReward(
            newRetailReward,
            newManufactureReward,
            newDeliverReward,
            newPackageReward
        );
        
        Assert.equal(newManufactureReward,supplyChain.manufacture_rewards(),"manufacture_rewards should be same");
        Assert.equal(newPackageReward,supplyChain.package_rewards(),"package_rewards should be same");
        Assert.equal(newDeliverReward,supplyChain.deliver_rewards(),"deliver_rewards should be same");
        Assert.equal(newRetailReward,supplyChain.retail_rewards(),"retail_rewards should be same");
    }
    
    // TEST12: complete workflow test
    function testCompleteSupplyChainFlow() public {
        // a new chain
        supplyChain.registerChain(
            "Complete Flow Product",
            "Complete Flow Description",
            200,
            2 ether
        );
        
        uint256 chainId = 2;
        
        // complete workflow
        supplyChain.approveChain(chainId);
        supplyChain.packageProduct(chainId);
        supplyChain.registerDistributor(chainId);
        supplyChain.deliverProduct(chainId);
        supplyChain.registerRetailor(chainId);
        supplyChain.retailProduct(chainId);
        
        // check final status
        SupplyChain.productStatus finalStatus = supplyChain.productStatuses(chainId);
        Assert.equal(uint(finalStatus), uint(SupplyChain.productStatus.Retailed), "Product should reach final retailed status");
        
        // check all process date
        (, , , uint256 packDate, uint256 retailDate, uint256 deliverDate, , , , uint256 mfgDate, ) = supplyChain.getHistory(chainId);
        Assert.ok(mfgDate > 0, "Manufacture date should be set");
        Assert.ok(packDate > 0, "Package date should be set");
        Assert.ok(deliverDate > 0, "Delivery date should be set");
        Assert.ok(retailDate > 0, "Retail date should be set");
    }
    
    // TEST13: error test duplicate approval
    function testDuplicateApproval() public {
        uint256 chainId = 1;
        
        // we already have chain1 approved, shouldnt be approved again
        try supplyChain.approveChain(chainId) {
            Assert.ok(false, "Duplicate approval should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "chain has already been approved", "Should fail with correct error message");
        } catch {
            Assert.ok(false, "Unexpected error type");
        }
    }
    
    // TEST14: invalid state
    function testInvalidStateTransition() public {
        uint256 chainId = 1;
        
        // package under wrong status
        try supplyChain.packageProduct(chainId) {
            Assert.ok(false, "Packaging already packaged product should fail");
        } catch Error(string memory reason) {
            Assert.ok(true, "Correctly prevented invalid state transition");
        } catch {
            Assert.ok(false, "Unexpected error type");
        }
    }
    
    receive() external payable {}
}