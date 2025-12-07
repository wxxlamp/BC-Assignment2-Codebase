// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import "../src/P2Verified.sol";

contract DecentralizedEnergyCreditTradingPlatformTest is Test {
    DecentralizedEnergyCreditTradingPlatform token;

    address admin = address(0xA1);
    address producer1 = address(0xB1);
    address producer2 = address(0xB2);
    address buyer = address(0xC1);
    address user = address(0xD1);

    uint256 constant INITIAL_PRICE = 0.01 ether;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsBought(address indexed buyer, uint256 amount);
    event CreditsTransfered(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);

    function setUp() public {
        vm.prank(admin);
        token = new DecentralizedEnergyCreditTradingPlatform(INITIAL_PRICE);
    }

    function test_InitialState() public view {
        assertEq(token.name(), "MyRenewableEnergyCredit");
        assertEq(token.symbol(), "MREC");
        assertEq(token.decimals(), 18);
        assertEq(token.ADMIN(), admin);
        assertEq(token.PRICE(), INITIAL_PRICE);
        assertEq(token.totalRedeemed(), 0);
        assertEq(token.totalSupply(), 0);
    }

    function test_AdminCanRegisterProducer() public {
        vm.prank(admin);
        vm.expectEmit(true, false, false, true);
        emit ProducerRegistered(producer1);
        token.registerProducer(producer1);

        assertTrue(token.producers(producer1));
    }

    function test_RevertWhen_NonAdminRegistersProducer() public {
        vm.prank(user);
        vm.expectRevert(DecentralizedEnergyCreditTradingPlatform.NotAdmin.selector);
        token.registerProducer(producer1);
    }

    function test_ProducerCanMintCredits() public {
        vm.prank(admin);
        token.registerProducer(producer1);

        vm.prank(producer1);
        vm.expectEmit(true, false, false, true);
        emit CreditsMinted(producer1, 1000);
        token.mintCredits(1000);

        assertEq(token.balanceOf(producer1), 1000);
        assertEq(token.totalSupply(), 1000);
    }

    function test_RevertWhen_NonProducerMints() public {
        vm.prank(user);
        vm.expectRevert(DecentralizedEnergyCreditTradingPlatform.NotProducer.selector);
        token.mintCredits(100);
    }

    function test_RevertWhen_MintZero() public {
        vm.startPrank(admin);
        token.registerProducer(producer1);
        vm.stopPrank();

        vm.prank(producer1);
        vm.expectRevert(DecentralizedEnergyCreditTradingPlatform.InvalidAmount.selector);
        token.mintCredits(0);
    }

    function test_BuyCreditsSuccess() public {
        uint256 amount = 50;
        uint256 cost = amount * INITIAL_PRICE;
        vm.prank(admin);
        token.registerProducer(producer1);
        vm.deal(buyer, 10 ether);
        vm.prank(buyer);
        vm.expectEmit(true, false, false, true);
        emit CreditsBought(buyer, amount);
        token.buyCredits{value: cost}(amount);
        assertEq(token.balanceOf(buyer), amount);
        assertEq(token.totalSupply(), amount);
    }

    function test_BuyCreditsWithExactEther() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        token.buyCredits{value: 0.5 ether}(50);
        assertEq(token.balanceOf(buyer), 50);
    }

    function test_BuyCreditsWithExcessEther_RefundsCorrectly() public {
        vm.deal(buyer, 1 ether);
        uint256 buyerBalanceBefore = buyer.balance;
        vm.prank(buyer);
        token.buyCredits{value: 1 ether}(50);
        assertEq(token.balanceOf(buyer), 50);
        assertEq(buyer.balance, buyerBalanceBefore - 0.5 ether);
    }

    function test_RevertWhen_InsufficientPayment() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        vm.expectRevert(DecentralizedEnergyCreditTradingPlatform.InsufficientPayment.selector);
        token.buyCredits{value: 0.4 ether}(50);
    }

    function test_TransferCredits() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        token.buyCredits{value: 0.5 ether}(50);
        vm.prank(buyer);
        vm.expectEmit(true, true, false, true);
        emit CreditsTransfered(buyer, user, 20);
        token.transferCredits(user, 20);
        assertEq(token.balanceOf(buyer), 30);
        assertEq(token.balanceOf(user), 20);
    }

    function test_RedeemCredits() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        token.buyCredits{value: 0.5 ether}(50);
        vm.prank(buyer);
        vm.expectEmit(true, false, false, true);
        emit CreditsRedeemed(buyer, 30);
        token.redeemCredits(30);
        assertEq(token.balanceOf(buyer), 20);
        assertEq(token.totalRedeemed(), 30);
        assertEq(token.totalSupply(), 20);
    }

    function test_RevertWhen_RedeemInsufficientBalance() public {
        vm.prank(buyer);
        vm.expectRevert(DecentralizedEnergyCreditTradingPlatform.InsufficientBalance.selector);
        token.redeemCredits(10);
    }

    function test_GetMarketSummary() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        token.buyCredits{value: 0.3 ether}(30);
        vm.prank(buyer);
        token.redeemCredits(10);
        (uint256 price, uint256 supply, uint256 redeemed) = token.getMarketSummary();
        assertEq(price, INITIAL_PRICE);
        assertEq(supply, 20);
        assertEq(redeemed, 10);
    }

    function test_MultipleProducers() public {
        vm.prank(admin);
        token.registerProducer(producer1);
        vm.prank(admin);
        token.registerProducer(producer2);
        vm.prank(producer1);
        token.mintCredits(1000);
        vm.prank(producer2);
        token.mintCredits(2000);
        assertEq(token.totalSupply(), 3000);
    }
}