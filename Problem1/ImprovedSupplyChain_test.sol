// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../assignment1/SupplyChainTracker.sol";

contract ImprovedSupplyChainTest {
    ImprovedSupplyChain supplyChain;
    
    address payable manufacturer;
    address payable distributor; 
    address payable retailer;
    address payable unauthorizedUser;
    
    string constant PRODUCT_NAME = "Test Product";
    string constant PRODUCT_DESCRIPTION = "Test Description";
    string constant TRANSFER_STATUS = "Shipped to Distributor";
    string constant LOCATION_DETAILS = "Warehouse A";
    string constant UPDATE_STATUS = "Quality Checked";
    
    uint256 testProductId;
    uint256 secondProductId;

    struct Actor {
        address payable addr;
        string name;
    }
    
    Actor manufacturerActor;
    Actor distributorActor;
    Actor retailerActor;
    Actor unauthorizedActor;

    function beforeAll() public {
        manufacturerActor = Actor(payable(address(this)), "Manufacturer");
        distributorActor = Actor(payable(address(0x123)), "Distributor");
        retailerActor = Actor(payable(address(0x456)), "Retailer");
        unauthorizedActor = Actor(payable(address(0x789)), "Unauthorized");
        
        manufacturer = manufacturerActor.addr;
        distributor = distributorActor.addr;
        retailer = retailerActor.addr;
        unauthorizedUser = unauthorizedActor.addr;
        
        supplyChain = new ImprovedSupplyChain(manufacturer, distributor, retailer);
        testProductId = supplyChain.createProduct(PRODUCT_NAME, PRODUCT_DESCRIPTION);
    }

    function testConstructor() public {
        Assert.equal(supplyChain.manufacturer(), manufacturer, "Manufacturer address should match");
        Assert.equal(supplyChain.distributor(), distributor, "Distributor address should match");
        Assert.equal(supplyChain.retailer(), retailer, "Retailer address should match");
    }

    function testProductCreation() public {
        secondProductId = supplyChain.createProduct("Second Product", "Another test product");
        
        (ImprovedSupplyChain.Product memory product, address currentHolder) = supplyChain.getProductInfo(secondProductId);
        
        Assert.equal(product.productId, secondProductId, "Product ID should match");
        Assert.equal(product.name, "Second Product", "Product name should match");
        Assert.equal(product.description, "Another test product", "Product description should match");
        Assert.equal(product.createdBy, manufacturer, "Creator should be manufacturer");
        Assert.equal(product.currentHolder, manufacturer, "Initial holder should be manufacturer");
        Assert.equal(currentHolder, manufacturer, "Current holder should be manufacturer");
        Assert.ok(product.exists, "Product should exist");
    }

    function testProductTransfer() public {
        uint256 initialRewardBalance = supplyChain.rewardBalance(manufacturer);
        
        supplyChain.transferProduct(testProductId, distributor, TRANSFER_STATUS, LOCATION_DETAILS);
        
        (ImprovedSupplyChain.Product memory product, address currentHolder) = supplyChain.getProductInfo(testProductId);
        Assert.equal(product.currentHolder, distributor, "Product holder should be distributor after transfer");
        Assert.equal(currentHolder, distributor, "Current holder should be distributor");
        
        uint256 finalRewardBalance = supplyChain.rewardBalance(manufacturer);
        uint256 rewardAmount = supplyChain.REWARD_AMOUNT();
        Assert.equal(finalRewardBalance - initialRewardBalance, rewardAmount, "Reward should be credited to manufacturer");
        
        uint256[] memory manufacturerProducts = supplyChain.getProductsByHolder(manufacturer);
        uint256[] memory distributorProducts = supplyChain.getProductsByHolder(distributor);
        
        Assert.equal(manufacturerProducts.length, 1, "Manufacturer should have 1 product");
        Assert.equal(manufacturerProducts[0], secondProductId, "Manufacturer should have second product");
        Assert.equal(distributorProducts.length, 1, "Distributor should have 1 product");
        Assert.equal(distributorProducts[0], testProductId, "Distributor should have test product");
    }

    function testStatusUpdate() public {
        uint256 initialRewardBalance = supplyChain.rewardBalance(manufacturer);
        
        supplyChain.updateStatus(secondProductId, UPDATE_STATUS, "Manufacturing Facility");
        
        uint256 finalRewardBalance = supplyChain.rewardBalance(manufacturer);
        uint256 rewardAmount = supplyChain.REWARD_AMOUNT();
        Assert.equal(finalRewardBalance - initialRewardBalance, rewardAmount, "Reward should be credited for status update");
        
        ImprovedSupplyChain.StatusRecord[] memory history = supplyChain.getProductHistory(secondProductId);
        Assert.equal(history.length, 2, "Should have creation and update records");
        
        ImprovedSupplyChain.StatusRecord memory lastRecord = history[history.length - 1];
        Assert.equal(lastRecord.status, UPDATE_STATUS, "Last status should be the update");
        Assert.equal(lastRecord.submittedBy, manufacturer, "Should be submitted by manufacturer");
    }

    function testProductHistory() public {
        ImprovedSupplyChain.StatusRecord[] memory history = supplyChain.getProductHistory(testProductId);
        
        Assert.ok(history.length >= 2, "Should have at least 2 history records");
        Assert.equal(history[0].status, "Product Created", "First record should be product creation");
        Assert.equal(history[0].newHolder, manufacturer, "Initial holder should be manufacturer");
        Assert.equal(history[1].status, TRANSFER_STATUS, "Second record should be transfer status");
        Assert.equal(history[1].previousHolder, manufacturer, "Previous holder should be manufacturer");
        Assert.equal(history[1].newHolder, distributor, "New holder should be distributor");
    }

    function testQueryFunctions() public {
        uint256[] memory retailerProducts = supplyChain.getProductsByHolder(retailer);
        Assert.equal(retailerProducts.length, 0, "Retailer should have no products initially");
        
        bool isHeldByDistributor = supplyChain.isProductHeldBy(testProductId, distributor);
        Assert.ok(isHeldByDistributor, "Product should be held by distributor");
        
        bool isHeldByManufacturer = supplyChain.isProductHeldBy(testProductId, manufacturer);
        Assert.ok(!isHeldByManufacturer, "Product should not be held by manufacturer");
        
        bool isHeldByRetailer = supplyChain.isProductHeldBy(testProductId, retailer);
        Assert.ok(!isHeldByRetailer, "Product should not be held by retailer");
    }

    function toString(address account) internal pure returns (string memory) {
        return toString(abi.encodePacked(account));
    }

    function toString(bytes memory data) internal pure returns (string memory) {
        bytes memory alphabet = "012345abcdef";
        bytes memory str = new bytes(2 + data.length * 2);
        str[0] = "0";
        str[1] = "x";
        for (uint256 i = 0; i < data.length; i++) {
            str[2 + i * 2] = alphabet[uint256(uint8(data[i] >> 4))];
            str[2 + i * 2 + 1] = alphabet[uint256(uint8(data[i] & 0x0f))];
        }
        return string(str);
    }

    function testConstants() public {
        uint256 rewardAmount = supplyChain.REWARD_AMOUNT();
        uint256 expectedReward = 100 * 10**18;
        Assert.equal(rewardAmount, expectedReward, "Reward amount should be 100 tokens");
    }

    function testProductCounter() public {
        uint256 counter = supplyChain.productCounter();
        Assert.ok(counter >= 2, "Should have at least 2 products created");
    }

    function testPermissionControls() public {
        try supplyChain.transferProduct(testProductId, manufacturer, "Unauthorized Transfer", "Test Location") {
            Assert.ok(false, "Should not allow transfer by non-holder");
        } catch {
            Assert.ok(true, "Correctly prevented unauthorized transfer");
        }
    }

    function testProductExistence() public {
        try supplyChain.getProductInfo(999) {
            Assert.ok(false, "Should revert for non-existent product");
        } catch {
            Assert.ok(true, "Correctly reverted for non-existent product");
        }
    }

    function testEmptyNameValidation() public {
        try supplyChain.createProduct("", "Empty name test") {
            Assert.ok(false, "Should not allow empty product name");
        } catch {
            Assert.ok(true, "Correctly prevented empty product name");
        }
    }
}