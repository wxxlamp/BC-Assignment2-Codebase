// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/EnergyCreditMarketplace.sol";

contract EnergyCreditMarketplaceTest is Test {
    
    EnergyCreditMarketplace market;
    uint256 constant PRICE = 1 wei;

    address admin = address(this);
    address producer = address(0x1);
    address user1 = address(0x2);
    address user2 = address(0x3);
    address hacker = address(0xbad);

    function setUp() public {
        vm.deal(admin, 100 ether);
        vm.deal(user1, 100 ether);
        vm.deal(user2, 100 ether);

        market = new EnergyCreditMarketplace(PRICE);
    }

    receive() external payable {}

    function testDeployment() public {
        assertEq(market.admin(), admin, "Admin should be deployer");
        assertEq(market.pricePerCreditWei(), PRICE, "Price mismatch");
    }

    function testDeployZeroPriceRevert() public {
        vm.expectRevert("price>0");
        new EnergyCreditMarketplace(0);
    }

    function testRegisterProducer() public {
        market.registerProducer(producer);
        assertTrue(market.isProducer(producer), "Producer registration failed");
    }

    function testRegisterProducerReverts() public {
        vm.prank(hacker);
        vm.expectRevert("only admin");
        market.registerProducer(producer);

        vm.expectRevert("zero address");
        market.registerProducer(address(0));

        market.registerProducer(producer);
        vm.expectRevert("already registered");
        market.registerProducer(producer);
    }

    function testMinting() public {
        market.registerProducer(producer);
        
        vm.prank(producer);
        market.mintCredits(100);

        assertEq(market.balanceOf(producer), 100, "Minting failed");
        assertEq(market.totalSupply(), 100, "Total supply mismatch");
    }

    function testMintingReverts() public {
        vm.prank(hacker);
        vm.expectRevert("only producer");
        market.mintCredits(100);

        market.registerProducer(producer);
        vm.prank(producer);
        vm.expectRevert("amount>0");
        market.mintCredits(0);
    }

    function testBuying() public {
        market.registerProducer(producer);
        vm.prank(producer);
        market.mintCredits(100);

        vm.prank(user1);
        market.buyCredits{value: 50}(50);

        assertEq(market.totalSold(), 50, "Total sold mismatch");
        assertEq(market.balanceOf(user1), 50, "User balance mismatch");
    }

    function testBuyingReverts() public {
        market.registerProducer(producer);
        vm.prank(producer);
        market.mintCredits(100);

        vm.startPrank(user1);

        vm.expectRevert("amount>0");
        market.buyCredits{value: 0}(0);

        vm.expectRevert("incorrect payment");
        market.buyCredits{value: 1 wei}(10); 

        vm.expectRevert("not enough supply");
        market.buyCredits{value: 101}(101);

        vm.stopPrank();
    }

    function testTransfer() public {
        market.registerProducer(producer);
        vm.prank(producer);
        market.mintCredits(100);
        
        vm.prank(user1);
        market.buyCredits{value: 50}(50); 

        vm.prank(user1);
        market.transferCredits(user2, 20);

        assertEq(market.balanceOf(user1), 30);
        assertEq(market.balanceOf(user2), 20);
    }

    function testTransferReverts() public {
        vm.startPrank(user1); 

        vm.expectRevert("zero address");
        market.transferCredits(address(0), 10);

        vm.expectRevert("amount>0");
        market.transferCredits(user2, 0);

  
        vm.expectRevert("insufficient credits");
        market.transferCredits(user2, 10);

        vm.stopPrank();
    }

    function testRedemption() public {
        market.registerProducer(producer);
        vm.prank(producer);
        market.mintCredits(100);

        vm.prank(producer);
        market.redeemCredits(20);

        (,, uint256 redeemed) = market.getMarketSummary();
        assertEq(redeemed, 20);
        assertEq(market.balanceOf(producer), 80);
    }

    function testRedemptionReverts() public {
        vm.startPrank(user1);

        vm.expectRevert("amount>0");
        market.redeemCredits(0);

        vm.expectRevert("insufficient credits");
        market.redeemCredits(10);
        
        vm.stopPrank();
    }
    
    function testUpdatePrice() public {
        market.updatePrice(2 wei);
        assertEq(market.pricePerCreditWei(), 2 wei);
    }

    function testUpdatePriceReverts() public {
        vm.prank(hacker);
        vm.expectRevert("only admin");
        market.updatePrice(5 wei);

        vm.expectRevert("price>0");
        market.updatePrice(0);
    }

    function testWithdraw() public {
        market.registerProducer(producer);
        vm.prank(producer);
        market.mintCredits(100);
        
        vm.prank(user1);
        market.buyCredits{value: 10}(10); 

        uint256 preBalance = admin.balance;

        market.withdraw(payable(admin), 10);
        
        assertEq(admin.balance, preBalance + 10);
    }

    function testWithdrawReverts() public {
        vm.prank(hacker);
        vm.expectRevert("only admin");
        market.withdraw(payable(hacker), 1);

        vm.expectRevert("zero address");
        market.withdraw(payable(address(0)), 1);

        vm.expectRevert("insufficient balance");
        market.withdraw(payable(admin), 1000 ether); 
    }

    function testAvailabilityLogicVuln() public {
        market.registerProducer(address(this));
        market.mintCredits(20);
        market.buyCredits{value: 10}(10);
        market.redeemCredits(10);
        market.buyCredits{value: 10}(10);
    }
}