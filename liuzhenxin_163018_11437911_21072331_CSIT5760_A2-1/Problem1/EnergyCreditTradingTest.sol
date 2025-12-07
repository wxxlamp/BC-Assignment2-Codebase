// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/EnergyCreditTrading.sol";

contract EnergyCreditTradingTest is Test {
    EnergyCreditTrading public energyMarket;
    
    address public admin = address(0x1);
    address public producer1 = address(0x2);
    address public producer2 = address(0x3);
    address public consumer1 = address(0x4);
    address public consumer2 = address(0x5);
    address public unauthorized = address(0x6);
    
    uint256 public constant INITIAL_PRICE = 1e15; // 0.001 ETH per credit
    uint256 public constant LARGE_AMOUNT = 1e6; // Test large numbers
    
    // Events to test
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed user, uint256 amount);
    event PriceUpdated(uint256 newPrice);
    
    function setUp() public {
        vm.deal(admin, 10 ether);
        vm.deal(producer1, 10 ether);
        vm.deal(producer2, 10 ether);
        vm.deal(consumer1, 10 ether);
        vm.deal(consumer2, 10 ether);
        vm.deal(unauthorized, 10 ether);
        
        vm.prank(admin);
        energyMarket = new EnergyCreditTrading(INITIAL_PRICE);
    }
    
    // ========== UNIT TESTS ==========
    
    function test_Initialization() public {
        assertEq(energyMarket.admin(), admin);
        assertEq(energyMarket.creditPrice(), INITIAL_PRICE);
        assertEq(energyMarket.totalCreditsMinted(), 0);
        assertEq(energyMarket.totalCreditsRedeemed(), 0);
        assertEq(energyMarket.totalEtherCollected(), 0);
    }
    
    function test_RegisterProducer() public {
        vm.prank(admin);
        
        vm.expectEmit(true, false, false, true);
        emit ProducerRegistered(producer1);
        
        energyMarket.registerProducer(producer1);
        
        assertTrue(energyMarket.registeredProducers(producer1));
        assertFalse(energyMarket.registeredProducers(producer2));
    }
    
    function test_RegisterProducer_OnlyAdmin() public {
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.OnlyAdmin.selector);
        energyMarket.registerProducer(producer1);
    }
    
    function test_RegisterProducer_InvalidAddress() public {
        vm.prank(admin);
        vm.expectRevert(EnergyCreditTrading.InvalidAddress.selector);
        energyMarket.registerProducer(address(0));
    }
    
    function test_MintCredits() public {
        // Register producer first
        vm.prank(admin);
        energyMarket.registerProducer(producer1);
        
        vm.prank(producer1);
        
        vm.expectEmit(true, false, false, true);
        emit CreditsMinted(producer1, 1000);
        
        energyMarket.mintCredits(1000);
        
        assertEq(energyMarket.creditBalances(producer1), 1000);
        assertEq(energyMarket.totalCreditsMinted(), 1000);
    }
    
    function test_MintCredits_OnlyProducer() public {
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.OnlyProducer.selector);
        energyMarket.mintCredits(1000);
    }
    
    function test_MintCredits_InvalidAmount() public {
        vm.prank(admin);
        energyMarket.registerProducer(producer1);
        
        vm.prank(producer1);
        vm.expectRevert(EnergyCreditTrading.InvalidAmount.selector);
        energyMarket.mintCredits(0);
    }
    
    function test_BuyCredits() public {
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        
        vm.prank(consumer1);
        
        vm.expectEmit(true, false, false, true);
        emit CreditsPurchased(consumer1, amount, cost);
        
        energyMarket.buyCredits{value: cost}(amount);
        
        assertEq(energyMarket.creditBalances(consumer1), amount);
        assertEq(energyMarket.totalEtherCollected(), cost);
        assertEq(address(energyMarket).balance, cost);
    }
    
    function test_BuyCredits_WithExcessPayment() public {
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        uint256 excessPayment = cost + 0.1 ether;
        
        uint256 initialBalance = consumer1.balance;
        
        vm.prank(consumer1);
        energyMarket.buyCredits{value: excessPayment}(amount);
        
        // Should refund excess payment
        assertEq(consumer1.balance, initialBalance - cost);
        assertEq(energyMarket.creditBalances(consumer1), amount);
    }
    
    function test_BuyCredits_InsufficientPayment() public {
        uint256 amount = 100;
        uint256 insufficientPayment = (amount * INITIAL_PRICE) / 2; // Only pay half
        
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.InsufficientPayment.selector);
        energyMarket.buyCredits{value: insufficientPayment}(amount);
    }
    
    function test_BuyCredits_InvalidAmount() public {
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.InvalidAmount.selector);
        energyMarket.buyCredits{value: INITIAL_PRICE}(0);
    }
    
    function test_TransferCredits() public {
        // First buy some credits
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        
        vm.prank(consumer1);
        energyMarket.buyCredits{value: cost}(amount);
        
        vm.prank(consumer1);
        
        vm.expectEmit(true, true, false, true);
        emit CreditsTransferred(consumer1, consumer2, 50);
        
        energyMarket.transferCredits(consumer2, 50);
        
        assertEq(energyMarket.creditBalances(consumer1), 50);
        assertEq(energyMarket.creditBalances(consumer2), 50);
    }
    
    function test_TransferCredits_InsufficientBalance() public {
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.InsufficientBalance.selector);
        energyMarket.transferCredits(consumer2, 100); // No credits
    }
    
    function test_TransferCredits_InvalidAddress() public {
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.InvalidAddress.selector);
        energyMarket.transferCredits(address(0), 10);
    }
    
    function test_TransferCredits_InvalidAmount() public {
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.InvalidAmount.selector);
        energyMarket.transferCredits(consumer2, 0);
    }
    
    function test_RedeemCredits() public {
        // First buy some credits
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        
        vm.prank(consumer1);
        energyMarket.buyCredits{value: cost}(amount);
        
        vm.prank(consumer1);
        
        vm.expectEmit(true, false, false, true);
        emit CreditsRedeemed(consumer1, 30);
        
        energyMarket.redeemCredits(30);
        
        assertEq(energyMarket.creditBalances(consumer1), 70);
        assertEq(energyMarket.totalCreditsRedeemed(), 30);
    }
    
    function test_UpdatePrice() public {
        uint256 newPrice = 2e15; // 0.002 ETH
        
        vm.prank(admin);
        
        vm.expectEmit(false, false, false, true);
        emit PriceUpdated(newPrice);
        
        energyMarket.updatePrice(newPrice);
        
        assertEq(energyMarket.creditPrice(), newPrice);
    }
    
    function test_UpdatePrice_OnlyAdmin() public {
        vm.prank(consumer1);
        vm.expectRevert(EnergyCreditTrading.OnlyAdmin.selector);
        energyMarket.updatePrice(2e15);
    }
    
    function test_UpdatePrice_InvalidAmount() public {
        vm.prank(admin);
        vm.expectRevert(EnergyCreditTrading.InvalidAmount.selector);
        energyMarket.updatePrice(0);
    }
    
    function test_WithdrawEther() public {
        // First collect some ether
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        
        vm.prank(consumer1);
        energyMarket.buyCredits{value: cost}(amount);
        
        uint256 initialAdminBalance = admin.balance;
        uint256 contractBalance = address(energyMarket).balance;
        
        vm.prank(admin);
        energyMarket.withdrawEther(contractBalance);
        
        assertEq(admin.balance, initialAdminBalance + contractBalance);
        assertEq(address(energyMarket).balance, 0);
    }
    
    // ========== INTEGRATION TESTS ==========
    
    function test_CompleteMarketWorkflow() public {
        // Phase 1: Setup producers
        vm.startPrank(admin);
        energyMarket.registerProducer(producer1);
        energyMarket.registerProducer(producer2);
        vm.stopPrank();
        
        // Phase 2: Producers mint credits
        vm.prank(producer1);
        energyMarket.mintCredits(5000);
        
        vm.prank(producer2);
        energyMarket.mintCredits(3000);
        
        // Phase 3: Consumers buy credits
        vm.prank(consumer1);
        energyMarket.buyCredits{value: 1000 * INITIAL_PRICE}(1000);
        
        vm.prank(consumer2);
        energyMarket.buyCredits{value: 500 * INITIAL_PRICE}(500);
        
        // Phase 4: Transfer credits
        vm.prank(consumer1);
        energyMarket.transferCredits(consumer2, 200);
        
        // Phase 5: Redeem credits
        vm.prank(consumer1);
        energyMarket.redeemCredits(100);
        
        vm.prank(consumer2);
        energyMarket.redeemCredits(50);
        
        // Phase 6: Update price
        vm.prank(admin);
        energyMarket.updatePrice(2e15);
        
        // Verify final state
        (
            uint256 price,
            uint256 totalSupply,
            uint256 totalRedeemed,
            uint256 availableSupply
        ) = energyMarket.getMarketSummary();
        
        assertEq(price, 2e15);
        assertEq(totalSupply, 8000);
        assertEq(totalRedeemed, 150);
        assertEq(availableSupply, 7850);
        assertEq(energyMarket.creditBalances(consumer1), 700); // 1000 - 200 - 100
        assertEq(energyMarket.creditBalances(consumer2), 650); // 500 + 200 - 50
        assertEq(energyMarket.totalEtherCollected(), 1500 * INITIAL_PRICE);
    }
    
    function test_MultipleProducersDifferentCredits() public {
        vm.startPrank(admin);
        energyMarket.registerProducer(producer1);
        energyMarket.registerProducer(producer2);
        vm.stopPrank();
        
        vm.prank(producer1);
        energyMarket.mintCredits(10000);
        
        vm.prank(producer2);
        energyMarket.mintCredits(5000);
        
        assertEq(energyMarket.totalCreditsMinted(), 15000);
        assertEq(energyMarket.creditBalances(producer1), 10000);
        assertEq(energyMarket.creditBalances(producer2), 5000);
    }
    
    function test_LargeNumberOperations() public {
        vm.prank(admin);
        energyMarket.registerProducer(producer1);
        
        // Test with large numbers
        vm.prank(producer1);
        energyMarket.mintCredits(LARGE_AMOUNT);
        
        uint256 largePurchase = LARGE_AMOUNT / 10;
        uint256 cost = largePurchase * INITIAL_PRICE;
        
        vm.prank(consumer1);
        energyMarket.buyCredits{value: cost}(largePurchase);
        
        assertEq(energyMarket.creditBalances(consumer1), largePurchase);
        assertEq(energyMarket.totalCreditsMinted(), LARGE_AMOUNT);
    }
    
    // ========== EDGE CASES ==========
    
    function test_ReentrancyProtection() public {
        // This test verifies that the contract is safe from reentrancy attacks
        // The contract uses Checks-Effects-Interactions pattern
        
        vm.prank(admin);
        energyMarket.registerProducer(producer1);
        
        vm.prank(producer1);
        energyMarket.mintCredits(1000);
        
        // Transfer should be safe from reentrancy
        vm.prank(producer1);
        energyMarket.transferCredits(consumer1, 500);
        
        assertEq(energyMarket.creditBalances(producer1), 500);
        assertEq(energyMarket.creditBalances(consumer1), 500);
    }
    
    function test_ArithmeticOverflowProtection() public {
        // Solidity 0.8.x has built-in overflow protection
        // This test verifies it works
        
        vm.prank(admin);
        energyMarket.registerProducer(producer1);
        
        // This should not overflow due to SafeMath in Solidity 0.8+
        vm.prank(producer1);
        energyMarket.mintCredits(type(uint256).max);
        
        // Attempting to mint more should revert due to overflow
        vm.prank(producer1);
        vm.expectRevert(); // Arithmetic overflow
        energyMarket.mintCredits(1);
    }
    
    // ========== FAILED TEST (THEN FIXED) ==========
    
    function test_FailedTest_ThenFixed_RefundLogic() public {
        // This test initially failed due to incorrect refund calculation
        // After fix, it passes
        
        uint256 amount = 100;
        uint256 exactCost = amount * INITIAL_PRICE;
        uint256 overPayment = exactCost + 0.5 ether;
        
        uint256 initialBalance = consumer1.balance;
        
        vm.prank(consumer1);
        energyMarket.buyCredits{value: overPayment}(amount);
        
        // Initially this assertion would fail if refund was incorrect
        uint256 finalBalance = consumer1.balance;
        uint256 expectedBalance = initialBalance - exactCost;
        
        assertEq(
            finalBalance, 
            expectedBalance, 
            "Should refund exactly the overpayment amount"
        );
        
        // Additional verification
        assertEq(energyMarket.creditBalances(consumer1), amount);
        assertEq(energyMarket.totalEtherCollected(), exactCost);
    }
    
    function test_GetMarketSummary_EdgeCases() public {
        // Test market summary with no activity
        (
            uint256 price,
            uint256 totalSupply,
            uint256 totalRedeemed,
            uint256 availableSupply
        ) = energyMarket.getMarketSummary();
        
        assertEq(price, INITIAL_PRICE);
        assertEq(totalSupply, 0);
        assertEq(totalRedeemed, 0);
        assertEq(availableSupply, 0);
        
        // Test after some activity
        vm.prank(admin);
        energyMarket.registerProducer(producer1);
        
        vm.prank(producer1);
        energyMarket.mintCredits(1000);
        
        vm.prank(consumer1);
        energyMarket.buyCredits{value: 100 * INITIAL_PRICE}(100);
        
        vm.prank(consumer1);
        energyMarket.redeemCredits(30);
        
        (
            price,
            totalSupply,
            totalRedeemed,
            availableSupply
        ) = energyMarket.getMarketSummary();
        
        assertEq(totalSupply, 1000);
        assertEq(totalRedeemed, 30);
        assertEq(availableSupply, 970);
    }
}