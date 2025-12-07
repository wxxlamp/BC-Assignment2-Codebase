// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/Q2_EnergyCredit.sol";
import "../contracts/TestHelpers.sol";

contract EnergyCreditTest {
    EnergyCredit ec;
    ECNonAdminCaller nonAdmin;

    uint256 constant PRICE = 1000;

    function beforeAll() public {
        ec = new EnergyCredit(PRICE); // this contract is admin
        nonAdmin = new ECNonAdminCaller();
    }

    function testConstructorSetsAdminAndPrice() public {
        Assert.equal(ec.admin(), address(this), "Admin should be this test contract");
        Assert.equal(ec.pricePerCredit(), PRICE, "Initial price should match");
    }

    function testOnlyAdminCanRegisterProducer() public {
        // non-admin should fail
        try nonAdmin.tryRegisterProducer(ec, address(0x1234)) {
            Assert.ok(false, "Non-admin should not be able to register producer");
        } catch {
            // expected revert
        }

        // admin registers producer
        ec.registerProducer(address(this));
        bool isProd = ec.isProducer(address(this));
        Assert.ok(isProd, "This contract should be a registered producer");
    }

    function testMintCredits() public {
        // this contract is a registered producer now
        // minting zero should fail
        try ec.mintCredits(0) {
            Assert.ok(false, "Minting 0 credits should fail");
        } catch {
            // expected
        }

        // mint 100 credits
        ec.mintCredits(100);
        uint256 inv = ec.marketInventory();
        uint256 totalSupply = ec.totalSupply();
        uint256 totalIssued = ec.totalIssued();

        Assert.equal(inv, uint256(100), "Inventory should be 100");
        Assert.equal(totalSupply, uint256(100), "Total supply should be 100");
        Assert.equal(totalIssued, uint256(100), "Total issued should be 100");
    }

    function testUpdatePriceAndWithdrawReverts() public {
        // invalid price
        try ec.updatePrice(0) {
            Assert.ok(false, "Updating price to 0 should fail");
        } catch {
            // expected
        }

        uint256 newPrice = PRICE * 2;
        ec.updatePrice(newPrice);
        Assert.equal(ec.pricePerCredit(), newPrice, "Price should be updated");

        // contract balance is zero -> withdraw should fail
        try ec.withdrawFunds(payable(address(this)), 1) {
            Assert.ok(false, "Withdraw with zero balance should fail");
        } catch {
            // expected
        }
    }

    // allow this contract to receive ETH if ever needed
    receive() external payable {}
}
