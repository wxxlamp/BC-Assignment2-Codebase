// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/problem2.sol"; 

contract RenewableEnergyCreditsTest is Test {
    RenewableEnergyCredits public token;

    address admin = address(1);
    address producer = address(2);
    address user = address(3);
    address user2 = address(4);

    uint256 initialPrice = 0.01 ether;

    function setUp() public {
       
        vm.prank(admin);
        token = new RenewableEnergyCredits(initialPrice);
    }

    // ---------------------------------------------------
    // 1. Deployment
    // ---------------------------------------------------

    function test_InitialState() public view {
        assertEq(token.admin(), admin);
        assertEq(token.creditPrice(), initialPrice);
        assertEq(token.totalIssued(), 0);
        assertEq(token.totalSold(), 0);
        assertEq(token.totalRedeemed(), 0);
    }

    function test_ConstructorRevertIfZeroPrice() public {
        vm.expectRevert("Price must be > 0");
        vm.prank(admin);
        new RenewableEnergyCredits(0);
    }

    // ---------------------------------------------------
    // 2. registerProducer
    // ---------------------------------------------------

    function test_AdminCanRegisterProducer() public {
        vm.prank(admin);
        token.registerProducer(producer);
        assertTrue(token.isProducer(producer));
    }

    function test_NonAdminCannotRegisterProducer() public {
        vm.prank(user);
        vm.expectRevert();
        token.registerProducer(producer);
    }

    function test_RevertIfRegisterZeroAddress() public {
        vm.prank(admin);
        vm.expectRevert("Producer cannot be zero");
        token.registerProducer(address(0));
    }

    // ---------------------------------------------------
    // 3. Mint credits
    // ---------------------------------------------------

    function test_ProducerCanMintCredits() public {
        vm.prank(admin);
        token.registerProducer(producer);

        vm.prank(producer);
        token.mintCredits(100);

        assertEq(token.balanceOf(producer), 100);
        assertEq(token.totalIssued(), 100);
    }

    function test_NonProducerCannotMint() public {
        vm.prank(user);
        vm.expectRevert();
        token.mintCredits(100);
    }

    function test_RevertIfMintZeroAmount() public {
        vm.prank(admin);
        token.registerProducer(producer);

        vm.prank(producer);
        vm.expectRevert("Amount must be greater than zero");
        token.mintCredits(0);
    }

    // ---------------------------------------------------
    // 4. buyCredits
    // ---------------------------------------------------

    function test_UserCanBuyCredits() public {
        uint256 amount = 5;
        uint256 cost = amount * initialPrice;

        vm.deal(user, 1 ether);

        vm.prank(user);
        token.buyCredits{value: cost}(amount);

        assertEq(token.balanceOf(user), amount);
        assertEq(token.totalIssued(), amount);
        assertEq(token.totalSold(), amount);
    }

    function test_RevertIfNotEnoughEther() public {
        vm.deal(user, 1 ether);
        vm.prank(user);
        vm.expectRevert("Insufficient Ether balance");
        token.buyCredits{value: 1 wei}(10);
    }

    function test_ExcessEtherGetsRefunded() public {
        uint256 amount = 1;
        uint256 cost = amount * initialPrice;

        vm.deal(user, 1 ether);

        uint256 beforeBalance = user.balance;

        vm.prank(user);
        token.buyCredits{value: cost + 0.02 ether}(amount);

        // Should receive refund
        assertGt(user.balance, beforeBalance - cost - 0.001 ether);
    }

    // ---------------------------------------------------
    // 5. transferCredits
    // ---------------------------------------------------

    function test_UserCanTransferCredits() public {
        vm.prank(admin);
        token.registerProducer(producer);

        vm.prank(producer);
        token.mintCredits(50);

        vm.prank(producer);
        token.transferCredits(user, 20);

        assertEq(token.balanceOf(user), 20);
        assertEq(token.balanceOf(producer), 30);
    }

    function test_RevertIfTransferZero() public {
        vm.prank(admin);
        token.registerProducer(producer);

        vm.prank(producer);
        vm.expectRevert("Amount must be greater than zero");
        token.transferCredits(user, 0);
    }

    // ---------------------------------------------------
    // 6. redeemCredits
    // ---------------------------------------------------

    function test_UserCanRedeemCredits() public {
        vm.prank(admin);
        token.registerProducer(producer);

        vm.prank(producer);
        token.mintCredits(40);

        vm.prank(producer);
        token.redeemCredits(10);

        assertEq(token.balanceOf(producer), 30);
        assertEq(token.totalRedeemed(), 10);
    }

    function test_RevertIfRedeemWithoutEnoughBalance() public {
        vm.prank(user);
        vm.expectRevert("Insufficient balance");
        token.redeemCredits(10);
    }

    function test_RevertIfRedeemZero() public {
        vm.prank(user);
        vm.expectRevert("Amount must be greater than zero");
        token.redeemCredits(0);
    }

    // ---------------------------------------------------
    // 7. setPerCreditPrice
    // ---------------------------------------------------

    function test_AdminCanUpdatePrice() public {
        vm.prank(admin);
        token.setPerCreditPrice(0.02 ether);

        assertEq(token.creditPrice(), 0.02 ether);
    }

    function test_NonAdminCannotUpdatePrice() public {
        vm.prank(user);
        vm.expectRevert();
        token.setPerCreditPrice(0.02 ether);
    }

    // ---------------------------------------------------
    // 8. getMarketSummary
    // ---------------------------------------------------

    function test_GetMarketSummary() public {
        vm.prank(admin);
        token.registerProducer(producer);

        vm.prank(producer);
        token.mintCredits(100);

        vm.prank(producer);
        token.redeemCredits(20);

        (uint256 price, uint256 supply, uint256 redeemed) = token.getMarketSummary();

        assertEq(price, initialPrice);
        assertEq(supply, 100);
        assertEq(redeemed, 20);
    }


}
