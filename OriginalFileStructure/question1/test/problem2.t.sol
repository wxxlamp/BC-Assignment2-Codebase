// SPDX-License-Identifier: GPL-2.0-or-later
// author: Byron Ding

// Means 0.8.0 or later version of Solidity
pragma solidity ^0.8.0;


import { RenewableEnergyCredits } from "../src/problem2.sol";
import { Test } from "forge-std/Test.sol";


contract RenewableEnergyCreditsTest is Test {

    RenewableEnergyCredits rec;

    address deployer = address(0x111);
    address producerAllowed = address(0x112);
    address producerNotAllowed = address(0x113);
    address buyer = address(0x114);
    
    address anyone = address(0x115);

    uint256 initialPrice = 1 gwei;

    function setUp() public {
        // fake the deployer address
        vm.prank(deployer);
        rec = new RenewableEnergyCredits(initialPrice);
        vm.stopPrank();
    }


    function testRegisterProducer() public {
        // try to register producer by non-deployer
        vm.prank(anyone);
        vm.expectRevert("Unauthorized: Only contract deployer(owner, admin) can perform this action");
        rec.registerProducer(producerAllowed);
        vm.stopPrank();

        // register producer by deployer
        // should pass
        vm.prank(deployer);
        rec.registerProducer(producerAllowed);
        vm.stopPrank();

    }

    // Then check the whitelist status
    // together with mint function
    function testMintByWhitelistedProducer() public {
        uint256 mintAmount = 100;

        // register producer by deployer
        vm.prank(deployer);
        rec.registerProducer(producerAllowed);
        vm.stopPrank();
        // mint by whitelisted producer
        vm.prank(producerAllowed);
        rec.mintCredits(mintAmount);
        vm.stopPrank();

        // test mint 0
        vm.startPrank(producerAllowed);
        vm.expectRevert("Amount must be greater than zero");
        rec.mintCredits(0);
        vm.stopPrank();

        // if not whitelisted, should revert
        vm.prank(producerNotAllowed);
        vm.expectRevert("Unauthorized: Only whitelisted producer(s) can perform this action");
        rec.mintCredits(mintAmount);
        vm.stopPrank();
    }

    // Test buy credits function
    function testBuyCredits() public {
        uint256 buyAmount = 10;
        uint256 totalPrice = buyAmount * initialPrice;

        // anyone can buy credits
        vm.startPrank(buyer);

        // try 0
        vm.expectRevert("Amount must be greater than zero");
        rec.buyCredits{value: 0}(0);

        // fake the money as 0
        vm.deal(buyer, 0);
        // insufficient Ether
        // should revert
        // Here, it is the ETH platform error message,
        // so expectRevert cannot catch it directly.
        // use Low Level call Send the Trade
        (bool success, ) = address(rec).call{value: totalPrice}(
            abi.encodeWithSignature("buyCredits(uint256)", buyAmount)
        );

        // Assert that the call failed
        assert(!success);

        // If fake input assume I have some Ether
        vm.expectRevert("Insufficient Ether balance");
        rec.buyCredits{value: 0}(buyAmount);
        vm.stopPrank();

        // check the balance
        uint256 buyerBalance = rec.balanceOf(buyer);
        // should still be 0, since the buy failed
        assertEq(buyerBalance, 0);
        


        // If there is really enough Ether
        vm.prank(buyer);
        vm.deal(buyer, totalPrice);
        rec.buyCredits{value: totalPrice}(buyAmount);
        vm.stopPrank();

        // check the balance again
        buyerBalance = rec.balanceOf(buyer);
        // should be equal to buyAmount
        assertEq(buyerBalance, buyAmount);
        // the deal should be 0 now
        // .balance for original Ether balance
        // balanceOf for token balance
        uint256 buyerDeal = buyer.balance;
        assertEq(buyerDeal, 0);

        // check the admin's Ether balance
        uint256 adminBalance = deployer.balance;
        // should be equal to totalPrice
        assertEq(adminBalance, totalPrice);
    }

    // testRedeemCredits
    function testTransferCredits() public {
        uint256 mintAmount = 100;
        uint256 transferAmount = 30;

        // register producer by deployer
        vm.startPrank(deployer);
        rec.registerProducer(producerAllowed);
        vm.stopPrank();

        // mint by whitelisted producer
        vm.startPrank(producerAllowed);
        rec.mintCredits(mintAmount);
        vm.stopPrank();

        // transfer some credits to producerNotAllowed
        vm.startPrank(producerAllowed);
        // try 0
        vm.expectRevert("Amount must be greater than zero");
        rec.transferCredits(producerNotAllowed, 0);
        // transfer
        rec.transferCredits(producerNotAllowed, transferAmount);
        vm.stopPrank();

        // check the balances
        uint256 producerBalance = rec.balanceOf(producerAllowed);
        uint256 buyerBalance = rec.balanceOf(producerNotAllowed);

        assertEq(producerBalance, mintAmount - transferAmount);
        assertEq(buyerBalance, transferAmount);
    }

    // testRedeemCredits
    function testRedeemCredits() public {
        uint256 mintAmount = 100;
        uint256 redeemAmount = 40;

        // register producer by deployer
        vm.prank(deployer);
        rec.registerProducer(producerAllowed);
        vm.stopPrank();

        // mint by whitelisted producer
        vm.prank(producerAllowed);
        rec.mintCredits(mintAmount);
        vm.stopPrank();

        // redeem credits
        vm.prank(producerAllowed);
        rec.redeemCredits(redeemAmount);
        vm.stopPrank();

        // check the balances
        uint256 producerBalance = rec.balanceOf(producerAllowed);
        assertEq(producerBalance, mintAmount - redeemAmount);
    }

    // test total supply
    function testTotalSupply() public {
        uint256 mintAmount1 = 100;
        uint256 mintAmount2 = 200;

        uint256 redeemAmount1 = 50;
        uint256 redeemAmount2 = 30;

        // register producer by deployer
        vm.prank(deployer);
        rec.registerProducer(producerAllowed);
        vm.stopPrank(); 

        // mint by whitelisted producer
        vm.prank(producerAllowed);
        rec.mintCredits(mintAmount1);
        vm.stopPrank();

        // buy by buyer
        uint256 totalPrice = mintAmount2 * initialPrice;
        vm.prank(buyer);
        vm.deal(buyer, totalPrice);
        rec.buyCredits{value: totalPrice}(mintAmount2);
        vm.stopPrank();

        // redeem by producer
        vm.prank(producerAllowed);
        rec.redeemCredits(redeemAmount1);
        vm.stopPrank();

        // redeem by producer
        vm.prank(producerAllowed);
        rec.redeemCredits(redeemAmount2);
        vm.stopPrank();

        // check the total supply
        (
            uint256 pricePerCredit,
            uint256 totalSupply,
            uint256 totalRedeemed
        ) = rec.getMarketSummary();

        assertEq(pricePerCredit, initialPrice);
        assertEq(totalSupply, mintAmount1 + mintAmount2);
        assertEq(totalRedeemed, redeemAmount1 + redeemAmount2);
    }


    // testAdjustCreditPrice
    function testAdjustCreditPrice() public {
        uint256 newPrice = 2 gwei;
        
        // only deployer can adjust price
        vm.prank(anyone);
        vm.expectRevert("Unauthorized: Only contract deployer(owner, admin) can perform this action");
        rec.setPerCreditPrice(newPrice);
        vm.stopPrank();

        // adjust price by deployer
        vm.prank(deployer);
        rec.setPerCreditPrice(newPrice);
        vm.stopPrank();

        // check the price
        (
            
            uint256 pricePerCredit,
            ,
            
        ) = rec.getMarketSummary();

        assertEq(pricePerCredit, newPrice);
    }
}
