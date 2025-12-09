// SPDX-License-Identifier: GPL-3.0
        
pragma solidity ^0.8.20;

// This import is automatically injected by Remix
import "remix_tests.sol"; 

// This import is required to use custom transaction context
// Although it may fail compilation in 'Solidity Compiler' plugin
// But it will work fine in 'Solidity Unit Testing' plugin
import "remix_accounts.sol";
import "./HW1Q1.sol";

// File name has to end with '_test.sol', this file can contain more than one testSuite contracts
contract HW1Q1_test {

    DecentralizedSupplyChainTracker supplyChainTracker;
    SupplyChainRewardToken rewardToken;
    
    address manufacturer;
    address distributor;
    address retailer;
    address admin;
    address unauthorized;

    /// 'beforeAll' runs before all other tests
    function beforeAll() public {
        // Get test accounts
        admin = TestsAccounts.getAccount(0);
        manufacturer = TestsAccounts.getAccount(1);
        distributor = TestsAccounts.getAccount(2);
        retailer = TestsAccounts.getAccount(3);
        unauthorized = TestsAccounts.getAccount(4);

        // Deploy reward token
        rewardToken = new SupplyChainRewardToken();

        // Deploy supply chain tracker
        supplyChainTracker = new DecentralizedSupplyChainTracker(
            manufacturer,
            distributor,
            retailer,
            address(rewardToken)
        );

        // Transfer some tokens to supply chain contract for rewards
        rewardToken.transfer(address(supplyChainTracker), 1000 * 10**18);
    }

    /// Test contract deployment
    function testContractDeployment() public {
        Assert.equal(supplyChainTracker.manufacturer(), manufacturer, "Manufacturer should be set correctly");
        Assert.equal(supplyChainTracker.distributor(), distributor, "Distributor should be set correctly");
        Assert.equal(supplyChainTracker.retailer(), retailer, "Retailer should be set correctly");
        Assert.equal(supplyChainTracker.admin(), address(this), "Admin should be set correctly");
        Assert.equal(supplyChainTracker.rewardToken(), address(rewardToken), "Reward token should be set correctly");
    }

    /// Test manufacturer updating status
    /// #sender: account-1
    function testManufacturerUpdateStatus() public {
        uint256 initialHistoryLength = supplyChainTracker.getHistoryLength();
        uint256 initialRewardBalance = supplyChainTracker.getRewardBalance(manufacturer);
        
        supplyChainTracker.updateStatus("Manufactured by producer");
        
        uint256 finalHistoryLength = supplyChainTracker.getHistoryLength();
        uint256 finalRewardBalance = supplyChainTracker.getRewardBalance(manufacturer);
        
        Assert.equal(finalHistoryLength, initialHistoryLength + 1, "History length should increase");
        Assert.equal(finalRewardBalance, initialRewardBalance + (10 * 10**18), "Manufacturer reward balance should increase");
        
        // Check the status update details
        DecentralizedSupplyChainTracker.StatusUpdate memory update = supplyChainTracker.getStatusUpdate(finalHistoryLength - 1);
        Assert.equal(update.status, "Manufactured by producer", "Status should be updated correctly");
        Assert.equal(update.updatedBy, manufacturer, "Status should be updated by manufacturer");
        Assert.equal(update.rewardAmount, 10 * 10**18, "Reward amount should be correct");
    }

    /// Test distributor updating status
    /// #sender: account-2
    function testDistributorUpdateStatus() public {
        uint256 initialHistoryLength = supplyChainTracker.getHistoryLength();
        
        supplyChainTracker.updateStatus("Shipped to distributor");
        
        uint256 finalHistoryLength = supplyChainTracker.getHistoryLength();
        Assert.equal(finalHistoryLength, initialHistoryLength + 1, "History length should increase");
        
        DecentralizedSupplyChainTracker.StatusUpdate memory update = supplyChainTracker.getStatusUpdate(finalHistoryLength - 1);
        Assert.equal(update.status, "Shipped to distributor", "Status should be updated correctly");
        Assert.equal(update.updatedBy, distributor, "Status should be updated by distributor");
    }

    /// Test retailer updating status
    /// #sender: account-3
    function testRetailerUpdateStatus() public {
        supplyChainTracker.updateStatus("Received by retailer");
        
        uint256 historyLength = supplyChainTracker.getHistoryLength();
        DecentralizedSupplyChainTracker.StatusUpdate memory update = supplyChainTracker.getStatusUpdate(historyLength - 1);
        
        Assert.equal(update.status, "Received by retailer", "Status should be updated correctly");
        Assert.equal(update.updatedBy, retailer, "Status should be updated by retailer");
    }

    /// Test unauthorized user cannot update status
    /// #sender: account-4
    function testUnauthorizedUpdateStatus() public {
        try supplyChainTracker.updateStatus("Unauthorized update") {
            Assert.ok(false, "Unauthorized update should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Caller is not authorized", "Should revert with correct error message");
        }
    }

    /// Test claiming rewards
    /// #sender: account-1
    function testClaimRewards() public {
        // First ensure manufacturer has rewards
        uint256 initialTokenBalance = rewardToken.balanceOf(manufacturer);
        uint256 initialRewardBalance = supplyChainTracker.getRewardBalance(manufacturer);
        
        // Only claim if there are rewards
        if (initialRewardBalance > 0) {
            supplyChainTracker.claimRewards();
            
            uint256 finalTokenBalance = rewardToken.balanceOf(manufacturer);
            uint256 finalRewardBalance = supplyChainTracker.getRewardBalance(manufacturer);
            
            Assert.equal(finalRewardBalance, 0, "Reward balance should be reset to 0");
            Assert.equal(finalTokenBalance, initialTokenBalance + initialRewardBalance, "Manufacturer should receive tokens");
        }
    }

    /// Test getting complete history
    function testGetHistory() public {
        DecentralizedSupplyChainTracker.StatusUpdate[] memory history = supplyChainTracker.getHistory();
        uint256 historyLength = supplyChainTracker.getHistoryLength();
        
        Assert.equal(history.length, historyLength, "History array length should match");
        Assert.ok(historyLength >= 1, "Should have at least one history entry");
        
        // Check initial deployment entry
        Assert.equal(history[0].status, "Contract Deployed", "First entry should be contract deployment");
    }

    /// Test contract funding
    /// #sender: account-0
    function testContractFunding() public {
        uint256 initialContractBalance = supplyChainTracker.getContractTokenBalance();
        uint256 fundAmount = 500 * 10**18;
        
        // Approve and fund
        rewardToken.approve(address(supplyChainTracker), fundAmount);
        supplyChainTracker.fundContract(fundAmount);
        
        uint256 finalContractBalance = supplyChainTracker.getContractTokenBalance();
        Assert.equal(finalContractBalance, initialContractBalance + fundAmount, "Contract balance should increase");
    }

    /// Test admin functions - update manufacturer
    /// #sender: account-0
    function testUpdateManufacturer() public {
        address newManufacturer = TestsAccounts.getAccount(5);
        
        supplyChainTracker.updateManufacturer(newManufacturer);
        
        Assert.equal(supplyChainTracker.manufacturer(), newManufacturer, "Manufacturer should be updated");
    }

    /// Test admin functions - update distributor
    /// #sender: account-0
    function testUpdateDistributor() public {
        address newDistributor = TestsAccounts.getAccount(6);
        
        supplyChainTracker.updateDistributor(newDistributor);
        
        Assert.equal(supplyChainTracker.distributor(), newDistributor, "Distributor should be updated");
    }

    /// Test admin functions - update retailer
    /// #sender: account-0
    function testUpdateRetailer() public {
        address newRetailer = TestsAccounts.getAccount(7);
        
        supplyChainTracker.updateRetailer(newRetailer);
        
        Assert.equal(supplyChainTracker.retailer(), newRetailer, "Retailer should be updated");
    }

    /// Test token transfer functionality
    /// #sender: account-0
    function testTokenTransfer() public {
        address recipient = TestsAccounts.getAccount(8);
        uint256 transferAmount = 100 * 10**18;
        uint256 initialBalance = rewardToken.balanceOf(recipient);
        
        rewardToken.transfer(recipient, transferAmount);
        
        uint256 finalBalance = rewardToken.balanceOf(recipient);
        Assert.equal(finalBalance, initialBalance + transferAmount, "Recipient should receive tokens");
    }

    /// Test token approval and transferFrom
    /// #sender: account-0
    function testTokenApproval() public {
        address spender = TestsAccounts.getAccount(9);
        uint256 approveAmount = 200 * 10**18;
        
        rewardToken.approve(spender, approveAmount);
        
        uint256 allowance = rewardToken.allowance(address(this), spender);
        Assert.equal(allowance, approveAmount, "Allowance should be set correctly");
    }

    /// Test initial status entry
    function testInitialStatus() public {
        DecentralizedSupplyChainTracker.StatusUpdate memory initialUpdate = supplyChainTracker.getStatusUpdate(0);
        
        Assert.equal(initialUpdate.status, "Contract Deployed", "Initial status should be contract deployment");
        Assert.equal(initialUpdate.updatedBy, address(this), "Initial status should be updated by deployer");
        Assert.equal(initialUpdate.rewardAmount, 0, "Initial status should have zero reward");
    }

    /// Test reward token properties
    function testRewardTokenProperties() public {
        Assert.equal(rewardToken.name(), "SupplyChainReward", "Token name should be correct");
        Assert.equal(rewardToken.symbol(), "SCR", "Token symbol should be correct");
        Assert.equal(rewardToken.decimals(), 18, "Token decimals should be 18");
        Assert.ok(rewardToken.totalSupply() > 0, "Token should have positive total supply");
    }

    /// Basic success test from template
    function checkSuccess() public {
        Assert.ok(2 == 2, 'should be true');
        Assert.greaterThan(uint(2), uint(1), "2 should be greater than to 1");
        Assert.lesserThan(uint(2), uint(3), "2 should be lesser than to 3");
    }

    /// Basic success test with return value
    function checkSuccess2() public pure returns (bool) {
        return true;
    }
    
    /// Expected failure test
    function checkFailure() public {
        Assert.notEqual(uint(1), uint(2), "1 should not be equal to 2");
    }
}