// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.4.22 <0.9.0;

import "../contracts/Q2_EnergyMarketPlace.sol";

contract testSuiteQ2 {
    address admin;
    address other;

    function setUp() public {
        admin = address(this);
        other = address(2);
    }

    function testMarketBasic() public {
        EnergyMarketPlace em = new EnergyMarketPlace(1);

        // register this test contract as a producer (admin is deployer)
        em.registerProducer(address(this));

        // mint credits as the registered producer
        em.mintCredits(5);

        // transfer some credits to another address
        em.transferCredits(other, 2);

        // redeem some credits
        em.redeemCredits(1);

        (uint256 price, uint256 supply, uint256 redeemed) = em
            .getMarketSummary();

        require(price == 1, "Price should be 1");
        // minted 5, redeemed 1 => supply should be 4
        require(supply == 4, "Total supply should be 4");
        require(redeemed == 1, "Total redeemed should be 1");
    }

    function testBuyCredits() public {
        EnergyMarketPlace em = new EnergyMarketPlace(2);

        // buy 3 credits, sending 6 wei (price is 2 wei per credit)
        em.buyCredits{value: 6}(3);

        (uint256 price, uint256 supply, uint256 redeemed) = em
            .getMarketSummary();

        require(price == 2, "Price should be 2");
        require(supply == 3, "Total supply should be 3");
        require(redeemed == 0, "Total redeemed should be 0");

        // try invalid purchase (insufficient funds)
        try em.buyCredits{value: 5}(3) {
            require(
                false,
                "Purchase should have failed due to insufficient funds"
            );
        } catch (bytes memory) {
            require(true, "Expected failure due to insufficient funds");
        }
    }
}
