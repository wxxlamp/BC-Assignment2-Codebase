// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "@forge-std/Test.sol";
import {EnergyCreditTrading} from "./EnergyCreditTrading.sol";

contract EnergyCreditTradingTest is Test {
    EnergyCreditTrading public energyCreditTrading;

    address public owner;
    address public producer1;
    address public producer2;
    address public consumer1;
    address public consumer2;
    address public addr1;
    address public addr2;

    uint256 public constant INITIAL_PRICE = 0.1 ether;

    function setUp() public {
        owner = address(this);
        producer1 = makeAddr("producer1");
        producer2 = makeAddr("producer2");
        consumer1 = makeAddr("consumer1");
        consumer2 = makeAddr("consumer2");
        addr1 = makeAddr("addr1");
        addr2 = makeAddr("addr2");

        energyCreditTrading = new EnergyCreditTrading(INITIAL_PRICE);

        // Give test addresses some ETH
        vm.deal(producer1, 100 ether);
        vm.deal(producer2, 100 ether);
        vm.deal(consumer1, 100 ether);
        vm.deal(consumer2, 100 ether);
        vm.deal(addr1, 100 ether);
        vm.deal(addr2, 100 ether);
    }

    // ============ DEPLOYMENT TESTS ============

    function test_InitialState() public view {
        assertEq(energyCreditTrading.OWNER(), owner);
        assertEq(energyCreditTrading.CREDIT_PRICE(), INITIAL_PRICE);
        assertEq(energyCreditTrading.totalSupply(), 0);
        assertEq(energyCreditTrading.totalRedeemed(), 0);
        assertEq(energyCreditTrading.creditBalances(owner), 0);
        assertEq(energyCreditTrading.creditBalances(producer1), 0);
    }

    // ============ PRODUCER REGISTRATION TESTS ============

    function test_RegisterProducer() public {
        energyCreditTrading.registerProducer(producer1);

        // Verify registration by allowing mint
        vm.prank(producer1);
        energyCreditTrading.mintCredits(100);

        assertEq(energyCreditTrading.creditBalances(producer1), 100);
    }

    function test_RegisterMultipleProducers() public {
        energyCreditTrading.registerProducer(producer1);
        energyCreditTrading.registerProducer(producer2);

        vm.prank(producer1);
        energyCreditTrading.mintCredits(50);

        vm.prank(producer2);
        energyCreditTrading.mintCredits(75);

        assertEq(energyCreditTrading.creditBalances(producer1), 50);
        assertEq(energyCreditTrading.creditBalances(producer2), 75);
    }

    function test_RegisterProducerOnlyOwner() public {
        vm.prank(producer1);
        vm.expectRevert("Caller is not the owner");
        energyCreditTrading.registerProducer(producer2);
    }

    // ============ MINT CREDITS TESTS ============

    function test_MintCredits() public {
        energyCreditTrading.registerProducer(producer1);

        vm.prank(producer1);
        energyCreditTrading.mintCredits(100);

        assertEq(energyCreditTrading.creditBalances(producer1), 100);
        assertEq(energyCreditTrading.totalSupply(), 100);
    }

    function test_MintCreditsAccumulation() public {
        energyCreditTrading.registerProducer(producer1);

        vm.startPrank(producer1);
        energyCreditTrading.mintCredits(50);
        energyCreditTrading.mintCredits(30);
        vm.stopPrank();

        assertEq(energyCreditTrading.creditBalances(producer1), 80);
        assertEq(energyCreditTrading.totalSupply(), 80);
    }

    function test_MintCreditsOnlyWhitelisted() public {
        vm.prank(producer1);
        vm.expectRevert("Producer is not whitelisted");
        energyCreditTrading.mintCredits(100);
    }

    function test_MintCreditsRevertNonProducer() public {
        vm.prank(consumer1);
        vm.expectRevert("Producer is not whitelisted");
        energyCreditTrading.mintCredits(100);
    }

    // ============ BUY CREDITS TESTS ============

    function test_BuyCreditsExactPayment() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        uint256 creditAmount = 10;
        uint256 totalCost = INITIAL_PRICE * creditAmount;

        vm.prank(consumer1);
        energyCreditTrading.buyCredits{value: totalCost}(creditAmount);

        assertEq(energyCreditTrading.creditBalances(consumer1), creditAmount);
        assertEq(energyCreditTrading.totalSupply(), 1010);
    }

    function test_BuyCreditsWithRefund() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        uint256 creditAmount = 5;
        uint256 totalCost = INITIAL_PRICE * creditAmount;
        uint256 excessPayment = 0.1 ether;
        uint256 totalPayment = totalCost + excessPayment;

        uint256 balanceBefore = consumer1.balance;

        vm.prank(consumer1);
        energyCreditTrading.buyCredits{value: totalPayment}(creditAmount);

        assertEq(energyCreditTrading.creditBalances(consumer1), creditAmount);
        assertEq(consumer1.balance, balanceBefore - totalCost);
    }

    function test_BuyCreditsInsufficientPayment() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        uint256 creditAmount = 10;
        uint256 insufficientPayment = (INITIAL_PRICE * creditAmount) - 1;

        vm.prank(consumer1);
        vm.expectRevert("Insufficient payment");
        energyCreditTrading.buyCredits{value: insufficientPayment}(creditAmount);
    }

    function test_BuyZeroCredits() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        vm.prank(consumer1);
        energyCreditTrading.buyCredits{value: 0}(0);

        assertEq(energyCreditTrading.creditBalances(consumer1), 0);
        assertEq(energyCreditTrading.totalSupply(), 1000);
    }

    // ============ TRANSFER CREDITS TESTS ============

    function test_TransferCredits() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.prank(consumer1);
        energyCreditTrading.transferCredits(consumer2, 50);

        assertEq(energyCreditTrading.creditBalances(consumer1), 50);
        assertEq(energyCreditTrading.creditBalances(consumer2), 50);
        assertEq(energyCreditTrading.totalSupply(), 1100); // Should remain unchanged
    }

    function test_TransferAllCredits() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.prank(consumer1);
        energyCreditTrading.transferCredits(consumer2, 100);

        assertEq(energyCreditTrading.creditBalances(consumer1), 0);
        assertEq(energyCreditTrading.creditBalances(consumer2), 100);
    }

    function test_TransferCreditsInsufficientBalance() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.prank(consumer1);
        vm.expectRevert("Insufficient balance");
        energyCreditTrading.transferCredits(consumer2, 150);
    }

    function test_TransferCreditsToZeroAddress() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.prank(consumer1);
        vm.expectRevert("Invalid recipient address");
        energyCreditTrading.transferCredits(address(0), 50);
    }

    // ============ REDEEM CREDITS TESTS ============

    function test_RedeemCredits() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.prank(consumer1);
        energyCreditTrading.redeemCredits(30);

        assertEq(energyCreditTrading.creditBalances(consumer1), 70);
        assertEq(energyCreditTrading.totalSupply(), 1070); // 1100 - 30
        assertEq(energyCreditTrading.totalRedeemed(), 30);
    }

    function test_RedeemAllCredits() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.prank(consumer1);
        energyCreditTrading.redeemCredits(100);

        assertEq(energyCreditTrading.creditBalances(consumer1), 0);
        assertEq(energyCreditTrading.totalSupply(), 1000); // 1100 - 100
        assertEq(energyCreditTrading.totalRedeemed(), 100);
    }

    function test_RedeemCreditsAccumulation() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.startPrank(consumer1);
        energyCreditTrading.redeemCredits(40);
        energyCreditTrading.redeemCredits(20);
        vm.stopPrank();

        assertEq(energyCreditTrading.creditBalances(consumer1), 40);
        assertEq(energyCreditTrading.totalSupply(), 1040); // 1100 - 60
        assertEq(energyCreditTrading.totalRedeemed(), 60);
    }

    function test_RedeemCreditsInsufficientBalance() public {
        _setupConsumerWithCredits(consumer1, 100);

        vm.prank(consumer1);
        vm.expectRevert("Insufficient balance");
        energyCreditTrading.redeemCredits(150);
    }

    // ============ MARKET SUMMARY TESTS ============

    function test_GetMarketSummaryInitial() public view {
        (uint256 price, uint256 supply, uint256 redeemed) = energyCreditTrading.getMarketSummary();

        assertEq(price, INITIAL_PRICE);
        assertEq(supply, 0);
        assertEq(redeemed, 0);
    }

    function test_GetMarketSummaryAfterTransactions() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(500);

        uint256 creditAmount = 50;
        uint256 totalCost = INITIAL_PRICE * creditAmount;
        vm.prank(consumer1);
        energyCreditTrading.buyCredits{value: totalCost}(creditAmount);

        vm.prank(consumer1);
        energyCreditTrading.redeemCredits(20);

        (uint256 price, uint256 supply, uint256 redeemed) = energyCreditTrading.getMarketSummary();

        assertEq(price, INITIAL_PRICE);
        assertEq(supply, 530); // 500 + 50 - 20
        assertEq(redeemed, 20);
    }

    // ============ ACCESS CONTROL TESTS ============

    function test_OnlyOwnerCanRegisterProducers() public {
        vm.prank(addr1);
        vm.expectRevert("Caller is not the owner");
        energyCreditTrading.registerProducer(producer1);
    }

    function test_AnyoneCanBuyCredits() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        uint256 creditAmount = 10;
        uint256 totalCost = INITIAL_PRICE * creditAmount;

        vm.prank(addr1);
        energyCreditTrading.buyCredits{value: totalCost}(creditAmount);

        vm.prank(addr2);
        energyCreditTrading.buyCredits{value: totalCost}(creditAmount);

        assertEq(energyCreditTrading.creditBalances(addr1), creditAmount);
        assertEq(energyCreditTrading.creditBalances(addr2), creditAmount);
    }

    function test_AnyoneCanTransferOwnCredits() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        uint256 creditAmount = 10;
        uint256 totalCost = INITIAL_PRICE * creditAmount;
        vm.prank(addr1);
        energyCreditTrading.buyCredits{value: totalCost}(creditAmount);

        vm.prank(addr1);
        energyCreditTrading.transferCredits(addr2, 5);

        assertEq(energyCreditTrading.creditBalances(addr1), 5);
        assertEq(energyCreditTrading.creditBalances(addr2), 5);
    }

    function test_AnyoneCanRedeemOwnCredits() public {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        uint256 creditAmount = 10;
        uint256 totalCost = INITIAL_PRICE * creditAmount;
        vm.prank(addr1);
        energyCreditTrading.buyCredits{value: totalCost}(creditAmount);

        vm.prank(addr1);
        energyCreditTrading.redeemCredits(3);

        assertEq(energyCreditTrading.creditBalances(addr1), 7);
        assertEq(energyCreditTrading.totalRedeemed(), 3);
    }

    // ============ FUZZ TESTS ============

    function testFuzz_MintCredits(uint256 amount) public {
        vm.assume(amount > 0 && amount <= type(uint128).max);

        energyCreditTrading.registerProducer(producer1);

        vm.prank(producer1);
        energyCreditTrading.mintCredits(amount);

        assertEq(energyCreditTrading.creditBalances(producer1), amount);
        assertEq(energyCreditTrading.totalSupply(), amount);
    }

    function testFuzz_BuyCredits(uint256 amount) public {
        vm.assume(amount > 0 && amount <= 1000);

        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(10000);

        uint256 totalCost = INITIAL_PRICE * amount;

        vm.prank(consumer1);
        energyCreditTrading.buyCredits{value: totalCost}(amount);

        assertEq(energyCreditTrading.creditBalances(consumer1), amount);
    }

    function testFuzz_TransferCredits(uint256 transferAmount) public {
        uint256 initialAmount = 1000;
        vm.assume(transferAmount <= initialAmount);

        _setupConsumerWithCredits(consumer1, initialAmount);

        vm.prank(consumer1);
        energyCreditTrading.transferCredits(consumer2, transferAmount);

        assertEq(energyCreditTrading.creditBalances(consumer1), initialAmount - transferAmount);
        assertEq(energyCreditTrading.creditBalances(consumer2), transferAmount);
    }

    function testFuzz_RedeemCredits(uint256 redeemAmount) public {
        uint256 initialAmount = 1000;
        vm.assume(redeemAmount <= initialAmount);

        _setupConsumerWithCredits(consumer1, initialAmount);
        uint256 initialSupply = energyCreditTrading.totalSupply();

        vm.prank(consumer1);
        energyCreditTrading.redeemCredits(redeemAmount);

        assertEq(energyCreditTrading.creditBalances(consumer1), initialAmount - redeemAmount);
        assertEq(energyCreditTrading.totalSupply(), initialSupply - redeemAmount);
        assertEq(energyCreditTrading.totalRedeemed(), redeemAmount);
    }

    // ============ HELPER FUNCTIONS ============

    function _setupConsumerWithCredits(address consumer, uint256 creditAmount) internal {
        energyCreditTrading.registerProducer(producer1);
        vm.prank(producer1);
        energyCreditTrading.mintCredits(1000);

        uint256 totalCost = INITIAL_PRICE * creditAmount;
        vm.prank(consumer);
        energyCreditTrading.buyCredits{value: totalCost}(creditAmount);
    }
}
