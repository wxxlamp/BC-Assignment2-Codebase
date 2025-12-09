// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol"; // Remix's built-in testing
import "../contracts/CSIT5760_HW1_2.sol";

contract RenewableEnergyCreditMarketTest {
    RenewableEnergyCreditMarket public market;
    address public admin = address(0x1);
    address public producer1 = address(0x2);
    address public producer2 = address(0x3);
    address public buyer1 = address(0x4);
    address public buyer2 = address(0x5);
    uint256 public initialPrice = 0.01 ether;

    // Initialize contract before tests
    constructor() {
        market = new RenewableEnergyCreditMarket(initialPrice);
    }

    // Test producer registration
    function testRegisterProducer() public {
        market.registerProducer(producer1);

        Assert.equal(market.isProducer(producer1), true, "Producer1 not registered");
        Assert.equal(market.isProducer(producer2), false, "Producer2 should not be registered");
    }

    // Test onlyProducer modifier
    function testOnlyProducer() public {
        bool reverted = false;
        try market.mintCredits(100) {
            // Should not reach here
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Non-producer should not mint credits");
    }

    // Test mintCredits with zero amount
    function testMintCreditsZeroAmount() public {
        market.registerProducer(producer1);

        bool reverted = false;
        try market.mintCredits(0) {
            // Should not reach here
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Zero mint should revert");
    }

    // Test buyCredits with insufficient payment
    function testBuyCreditsInsufficientPayment() public {
        bool reverted = false;
        try market.buyCredits{value: 0.005 ether}(10) {
            // Should not reach here
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Insufficient payment should revert");
    }

    // Test setPrice
    function testSetPrice() public {
        uint256 newPrice = 0.02 ether;
        market.setPrice(newPrice);

        Assert.equal(market.pricePerCredit(), newPrice, "Price not updated");
    }
}