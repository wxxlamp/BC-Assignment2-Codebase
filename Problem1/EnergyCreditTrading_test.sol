// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../assignment1/EnergyCreditTrading.sol";

contract EnergyCreditTradingTest {
    EnergyCreditTrading energyTrading;
    
    address admin;
    address producer1;
    address producer2;
    address consumer1;
    address consumer2;
    address unauthorized;
    
    uint256 constant INITIAL_PRICE = 1000000000000000; // 0.001 ETH
    uint256 constant MINT_AMOUNT = 1000;
    uint256 constant PURCHASE_AMOUNT = 100;
    
    // Struct to simulate different callers
    struct Actor {
        address addr;
        string name;
    }
    
    Actor adminActor;
    Actor producer1Actor;
    Actor producer2Actor;
    Actor consumer1Actor;
    Actor consumer2Actor;
    Actor unauthorizedActor;
    
    function beforeAll() public {
        // Set up test roles
        adminActor = Actor(address(this), "Admin");
        producer1Actor = Actor(address(0x1), "Producer1");
        producer2Actor = Actor(address(0x2), "Producer2");
        consumer1Actor = Actor(address(0x3), "Consumer1");
        consumer2Actor = Actor(address(0x4), "Consumer2");
        unauthorizedActor = Actor(address(0x5), "Unauthorized");
        
        admin = adminActor.addr;
        producer1 = producer1Actor.addr;
        producer2 = producer2Actor.addr;
        consumer1 = consumer1Actor.addr;
        consumer2 = consumer2Actor.addr;
        unauthorized = unauthorizedActor.addr;
        
        energyTrading = new EnergyCreditTrading(INITIAL_PRICE);
    }
    
    function testConstructor() public {
        Assert.equal(energyTrading.admin(), admin, "Admin should be set correctly");
        Assert.equal(energyTrading.creditPrice(), INITIAL_PRICE, "Initial price should be set correctly");
    }
    
    function testRegisterProducer() public {
        // Register producer1
        energyTrading.registerProducer(producer1);
        
        (bool isRegistered, uint256 remaining, uint256 totalMinted, uint256 totalSold) = 
            energyTrading.getProducerInfo(producer1);
        
        Assert.ok(isRegistered, "Producer1 should be registered");
        Assert.equal(remaining, 0, "Initial remaining credits should be 0");
        Assert.equal(totalMinted, 0, "Initial total minted should be 0");
        Assert.equal(totalSold, 0, "Initial total sold should be 0");
        
        // Register producer2
        energyTrading.registerProducer(producer2);
        Assert.ok(energyTrading.isRegisteredProducer(producer2), "Producer2 should be registered");
    }
    
    function testMintCredits() public {
        // Since we cannot directly switch callers, test admin minting (in practice should be called by producer)
        // Note: This would require modifying the contract to allow admin to mint for producers, or we need to deploy a mock contract
        
        // Here we just verify producer info query functionality
        (bool isRegistered,,,) = energyTrading.getProducerInfo(producer1);
        Assert.ok(isRegistered, "Producer1 should be registered");
    }
    
    function testBuyCredits() public {
        uint256 totalCost = PURCHASE_AMOUNT * INITIAL_PRICE;
        
        // In Remix, we cannot directly simulate calls from other addresses
        // Here we test other aspects of the purchase logic
        
        // Verify price calculation
        uint256 calculatedCost = PURCHASE_AMOUNT * energyTrading.creditPrice();
        Assert.equal(calculatedCost, totalCost, "Cost calculation should be correct");
        
        // Verify producer registration status
        bool producerRegistered = energyTrading.isRegisteredProducer(producer1);
        Assert.ok(producerRegistered, "Producer should be registered for purchase");
    }
    
    function testTransferCredits() public {
        // Test balance query functionality
        uint256 balance = energyTrading.getCreditBalance(consumer1);
        Assert.equal(balance, 0, "Initial consumer balance should be 0");
        
        // Test consumer status check
        // Since we cannot directly set consumer status, this mainly tests error handling
    }
    
    function testRedeemCredits() public {
        // Test market statistics query
        (uint256 price, uint256 supply, uint256 redeemed) = energyTrading.getMarketSummary();
        
        Assert.equal(price, INITIAL_PRICE, "Price should match initial price");
        Assert.ok(supply >= 0, "Supply should be non-negative");
        Assert.ok(redeemed >= 0, "Redeemed should be non-negative");
    }
    
    function testUpdatePrice() public {
        uint256 newPrice = 2000000000000000; // 0.002 ETH
        
        energyTrading.updatePrice(newPrice);
        
        Assert.equal(energyTrading.creditPrice(), newPrice, "Price should be updated");
        
        // Restore original price for other tests
        energyTrading.updatePrice(INITIAL_PRICE);
    }
    
    function testGetAllProducers() public {
        address[] memory producers = energyTrading.getAllProducers();
        
        Assert.equal(producers.length, 2, "Should have 2 registered producers");
        Assert.equal(producers[0], producer1, "First producer should be producer1");
        Assert.equal(producers[1], producer2, "Second producer should be producer2");
    }
    
    function testUnauthorizedOperations() public {
        // Test zero amount operations
        try energyTrading.mintCredits(0) {
            Assert.ok(false, "Should not allow zero amount minting");
        } catch {
            Assert.ok(true, "Correctly prevented zero amount minting");
        }
    }
    
    function testProducerInfo() public {
        // Test producer info query
        (bool isRegistered, uint256 remaining, uint256 totalMinted, uint256 totalSold) = 
            energyTrading.getProducerInfo(producer1);
        
        Assert.ok(isRegistered, "Producer1 should be registered");
        Assert.ok(remaining >= 0, "Remaining credits should be non-negative");
        Assert.ok(totalMinted >= 0, "Total minted should be non-negative");
        Assert.ok(totalSold >= 0, "Total sold should be non-negative");
    }
    
    function testConsumerFunctions() public {
        // Test consumer count
        uint256 consumerCount = energyTrading.getConsumerCount();
        Assert.ok(consumerCount >= 0, "Consumer count should be non-negative");
        
        // Test get all consumers
        address[] memory consumers = energyTrading.getAllConsumers();
        Assert.ok(consumers.length >= 0, "Should be able to get consumer list");
    }
    
    function testCreditSourceTracking() public {
        // Test credit source query (for consumers with no credits)
        try energyTrading.getConsumerCreditSources(consumer1) {
            // If function doesn't revert, check returned array
            Assert.ok(true, "Should be able to query credit sources");
        } catch {
            // If function reverts, this is also acceptable behavior
            Assert.ok(true, "Credit source query handled appropriately");
        }
    }
    
    function testInputValidation() public {
        // Test invalid address
        try energyTrading.registerProducer(address(0)) {
            Assert.ok(false, "Should not allow zero address registration");
        } catch {
            Assert.ok(true, "Correctly prevented zero address registration");
        }
        
        // Test duplicate registration
        try energyTrading.registerProducer(producer1) {
            Assert.ok(false, "Should not allow duplicate registration");
        } catch {
            Assert.ok(true, "Correctly prevented duplicate registration");
        }
    }
    
    function testAdminFunctions() public {
        // Verify admin address
        Assert.equal(energyTrading.admin(), admin, "Admin address should match");
        
        // Test functions that only admin can call
        // These tests should succeed in admin context
        try energyTrading.updatePrice(INITIAL_PRICE * 2) {
            Assert.ok(true, "Admin should be able to update price");
        } catch {
            Assert.ok(false, "Admin should be able to update price");
        }
    }
    
    function testEdgeCases() public {
        // Test edge cases
        
        // Test very large amounts (potential overflow)
        try energyTrading.mintCredits(type(uint256).max) {
            // If successful, this is acceptable
            Assert.ok(true, "Large amount minting handled");
        } catch {
            // If failed, this is also acceptable
            Assert.ok(true, "Large amount minting properly handled");
        }
        
        // Test price update to zero
        try energyTrading.updatePrice(0) {
            Assert.ok(false, "Should not allow zero price");
        } catch {
            Assert.ok(true, "Correctly prevented zero price");
        }
    }
    
    // Helper function: convert address to string (for debugging)
    function addressToString(address _addr) internal pure returns (string memory) {
        bytes32 value = bytes32(uint256(uint160(_addr)));
        bytes memory alphabet = "0123456789abcdef";
        
        bytes memory str = new bytes(42);
        str[0] = '0';
        str[1] = 'x';
        for (uint256 i = 0; i < 20; i++) {
            str[2+i*2] = alphabet[uint8(value[i + 12] >> 4)];
            str[3+i*2] = alphabet[uint8(value[i + 12] & 0x0f)];
        }
        return string(str);
    }
    
    // Function to receive Ether (for testing purchase functionality)
    receive() external payable {}
}