// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "contracts/Q2/EnergyCreditMarket.sol";

contract EnergyCreditMarketTest {

    EnergyCreditMarket market;

    address testContractAddress;

    function beforeEach() public {
        market = new EnergyCreditMarket(1 ether);

        // msg.sender inside EnergyCreditMarket = THIS TEST CONTRACT
        testContractAddress = address(this);
    }

    /// --------------------------------------------------------
    /// Constructor Test
    /// --------------------------------------------------------
    function testConstructor() public {
        Assert.equal(
            market.admin(),
            testContractAddress,
            "Admin should be the test contract"
        );
    }

    /// --------------------------------------------------------
    /// registerProducer + mintCredits
    /// --------------------------------------------------------
    function testMintCredits() public {
        // Register this test contract as a producer
        market.registerProducer(testContractAddress);

        // Now mintCredits() will succeed
        market.mintCredits(10);

        Assert.equal(
            market.balances(testContractAddress),
            10,
            "Minted credits should increase balance"
        );
    }

    /// --------------------------------------------------------
    /// transferCredits
    /// --------------------------------------------------------
    function testTransferCredits() public {
        market.registerProducer(testContractAddress);
        market.mintCredits(7);

        address user1 = address(0x12345);

        market.transferCredits(user1, 3);

        Assert.equal(
            market.balances(user1),
            3,
            "User1 should receive 3 credits"
        );

        Assert.equal(
            market.balances(testContractAddress),
            4,
            "Remaining balance should be 4"
        );
    }

    /// --------------------------------------------------------
    /// redeemCredits
    /// --------------------------------------------------------
    function testRedeemCredits() public {
        market.registerProducer(testContractAddress);
        market.mintCredits(10);

        market.redeemCredits(4);

        Assert.equal(
            market.balances(testContractAddress),
            6,
            "Balance should decrease after redeem"
        );
    }

    /// --------------------------------------------------------
    /// updatePrice
    /// --------------------------------------------------------
    function testUpdatePrice() public {
        market.updatePrice(2 ether);
        Assert.equal(
            market.pricePerCredit(),
            2 ether,
            "Price should be updated"
        );
    }
}
