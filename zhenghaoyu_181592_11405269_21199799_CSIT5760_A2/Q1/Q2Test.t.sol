// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Test.sol";
import "../src/Q2.sol";

contract Q2Test is Test {
    EnergyCreditTradingPlatform platform;

    address admin = address(0xA1);
    address producer = address(0xB1);
    address buyer = address(0xC1);
    address recipient = address(0xD1);

    uint256 initialPrice = 10;

    function setUp() public {
        vm.prank(admin);
        platform = new EnergyCreditTradingPlatform(initialPrice);
    }

    function testRegisterProducer() public {
        vm.prank(admin);
        platform.registerProducer(producer);
        assertTrue(platform.isProducer(producer));
    }

    function testSetPrice() public {
        uint256 newPrice = 20;
        vm.prank(admin);
        platform.setPrice(newPrice);
        assertEq(platform.priceWeiPerCredit(), newPrice);
    }

    function testMintCredits() public {
        vm.prank(admin);
        platform.registerProducer(producer);

        vm.prank(producer);
        platform.mintCredits(100);

        assertEq(platform.balanceOf(producer), 100);
        assertEq(platform.totalIssued(), 100);
    }

    function testBuyCredits() public {
        vm.prank(admin);
        platform.registerProducer(producer);

        vm.prank(producer);
        platform.mintCredits(50);

        uint256 amount = 10;
        uint256 cost = amount * initialPrice;

        vm.deal(buyer, cost);
        vm.prank(buyer);
        platform.buyCredits{value: cost}(producer, amount);

        assertEq(platform.balanceOf(producer), 40);
        assertEq(platform.balanceOf(buyer), 10);
        assertEq(platform.totalSold(), 10);
    }

    function testTransferCredits() public {
        vm.prank(admin);
        platform.registerProducer(producer);

        vm.prank(producer);
        platform.mintCredits(30);

        vm.prank(producer);
        platform.transferCredits(recipient, 10);

        assertEq(platform.balanceOf(producer), 20);
        assertEq(platform.balanceOf(recipient), 10);
    }

    function testRedeemCredits() public {
        vm.prank(admin);
        platform.registerProducer(producer);

        vm.prank(producer);
        platform.mintCredits(20);

        vm.prank(producer);
        platform.redeemCredits(5);

        assertEq(platform.balanceOf(producer), 15);
        assertEq(platform.totalRedeemed(), 5);
    }

    function testGetMarketSummary() public {
        vm.prank(admin);
        platform.registerProducer(producer);

        vm.prank(producer);
        platform.mintCredits(50);

        vm.prank(producer);
        platform.redeemCredits(20);

        (uint256 price, uint256 supply, uint256 redeemed) = platform.getMarketSummary();

        assertEq(price, initialPrice);
        assertEq(supply, 30);
        assertEq(redeemed, 20);
    }

    function testMintCredits2() public {
        vm.prank(admin);
        platform.registerProducer(producer);

        vm.prank(producer);
        platform.mintCredits(200);

        assertEq(platform.balanceOf(producer), 200);
    }

    function testWithdraw() public {
        vm.prank(admin);
        platform = new EnergyCreditTradingPlatform(initialPrice);

        vm.deal(address(platform), 1 ether);
        assertEq(address(platform).balance, 1 ether);

        uint256 adminBefore = admin.balance;

        vm.prank(admin);
        platform.withdraw();

        uint256 adminAfter = admin.balance;
        assertEq(adminAfter - adminBefore, 1 ether);

        assertEq(address(platform).balance, 0);
    }
}
