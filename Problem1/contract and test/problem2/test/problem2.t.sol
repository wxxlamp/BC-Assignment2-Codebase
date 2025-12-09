// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/problem2.sol";

contract EnergyCreditTradingTest is Test {
    EnergyCreditTrading public trading;
    
    address public admin;
    address public producer1;
    address public producer2;
    address public buyer1;
    address public buyer2;
    address public recipient;
    
    uint256 public constant INITIAL_PRICE = 0.01 ether;
    
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);
    event PriceUpdated(uint256 newPrice);
    
    function setUp() public {
        admin = address(this);
        producer1 = makeAddr("producer1");
        producer2 = makeAddr("producer2");
        buyer1 = makeAddr("buyer1");
        buyer2 = makeAddr("buyer2");
        recipient = makeAddr("recipient");
        
        trading = new EnergyCreditTrading(INITIAL_PRICE);
        
        // Fund test accounts
        vm.deal(buyer1, 100 ether);
        vm.deal(buyer2, 100 ether);
    }
    
    // ============================================
    // DEPLOYMENT TESTS
    // ============================================
    
    function test_Deployment_SetsCorrectAdmin() public view {
        assertEq(trading.admin(), admin);
    }
    
    function test_Deployment_SetsCorrectInitialPrice() public view {
        assertEq(trading.creditPrice(), INITIAL_PRICE);
    }
    
    function test_Deployment_InitializesZeroSupplyAndRedeemed() public view {
        assertEq(trading.totalSupplys(), 0);
        assertEq(trading.totalRedeemeds(), 0);
        assertEq(trading.totalSold(), 0);
    }
    
    function test_Deployment_RevertsWithZeroPrice() public {
        vm.expectRevert("Price must be > 0");
        new EnergyCreditTrading(0);
    }
    
    // ============================================
    // PRODUCER REGISTRATION TESTS
    // ============================================
    
    function test_RegisterProducer_Success() public {
        vm.expectEmit(true, false, false, false);
        emit ProducerRegistered(producer1);
        
        trading.registerProducer(producer1);
        
        assertTrue(trading.isRegisteredProducer(producer1));
    }
    
    function test_RegisterProducer_RevertsIfNotAdmin() public {
        vm.prank(buyer1);
        vm.expectRevert("EnergyCreditTrading: caller is not admin");
        trading.registerProducer(producer1);
    }
    
    function test_RegisterProducer_RevertsIfZeroAddress() public {
        vm.expectRevert("Invalid producer");
        trading.registerProducer(address(0));
    }
    
    function test_RegisterProducer_RevertsIfAlreadyRegistered() public {
        trading.registerProducer(producer1);
        
        vm.expectRevert("Already registered");
        trading.registerProducer(producer1);
    }
    
    // ============================================
    // MINTING TESTS
    // ============================================
    
    function test_MintCredits_Success() public {
        trading.registerProducer(producer1);
        
        vm.expectEmit(true, false, false, true);
        emit CreditsMinted(producer1, 1000);
        
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        assertEq(trading.creditBalances(producer1), 1000);
        assertEq(trading.totalSupplys(), 1000);
    }
    
    function test_MintCredits_RevertsIfNotRegistered() public {
        vm.prank(producer1);
        vm.expectRevert("EnergyCreditTrading: not a registered producer");
        trading.mintCredits(1000);
    }
    
    function test_MintCredits_RevertsIfZeroAmount() public {
        trading.registerProducer(producer1);
        
        vm.prank(producer1);
        vm.expectRevert("Amount must be > 0");
        trading.mintCredits(0);
    }
    
    function test_MintCredits_AccumulatesSupply() public {
        trading.registerProducer(producer1);
        trading.registerProducer(producer2);
        
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(producer2);
        trading.mintCredits(500);
        
        assertEq(trading.totalSupplys(), 1500);
    }
    
    // ============================================
    // BUYING CREDITS TESTS (FAILED-THEN-FIXED)
    // ============================================
    
    /* 
     * ❌ FAILED TEST - BEFORE FIX
     * Issue: The buyCredits function doesn't check if there are enough 
     * credits available in the system. Users can buy unlimited credits
     * even if no producer has minted them, creating credits out of thin air.
     * This breaks the fundamental supply mechanics.
     */
    /*
    function test_BuyCredits_FAILED_BuysWithoutSupply() public {
        // No producer has minted any credits
        assertEq(trading.totalSupplys(), 0);
        
        vm.prank(buyer1);
        // This should FAIL but currently SUCCEEDS - buyer can buy credits that don't exist!
        trading.buyCredits{value: 1 ether}(100);
        
        // Buyer now has 100 credits even though total supply is still 0
        assertEq(trading.creditBalances(buyer1), 100);
        assertEq(trading.totalSupplys(), 0); // Supply unchanged - credits created from nothing!
    }
    */
    
    /* 
     * ✅ FIXED TEST - AFTER FIX
     * Fix: Added supply check in buyCredits function
     * Now requires: (totalSupplys - totalSold) >= amount
     */
    function test_BuyCredits_FIXED_RevertsWhenInsufficientSupply() public {
        // No producer has minted any credits
        assertEq(trading.totalSupplys(), 0);
        
        vm.prank(buyer1);
        // Now correctly REVERTS when trying to buy credits that don't exist
        vm.expectRevert("Insufficient credits available");
        trading.buyCredits{value: 1 ether}(100);
    }
    
    function test_BuyCredits_Success() public {
        // Setup: Producer mints credits first
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        
        vm.expectEmit(true, false, false, true);
        emit CreditsPurchased(buyer1, amount, cost);
        
        vm.prank(buyer1);
        trading.buyCredits{value: cost}(amount);
        
        assertEq(trading.creditBalances(buyer1), amount);
        assertEq(trading.totalSold(), amount);
    }
    
    function test_BuyCredits_RevertsIfZeroAmount() public {
        vm.prank(buyer1);
        vm.expectRevert("Amount must be greater than zero");
        trading.buyCredits{value: 1 ether}(0);
    }
    
    function test_BuyCredits_RevertsIfInsufficientEther() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        
        vm.prank(buyer1);
        vm.expectRevert("Insufficient Ether sent");
        trading.buyCredits{value: cost - 1}(amount);
    }
    
    function test_BuyCredits_RefundsExcessEther() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        uint256 amount = 100;
        uint256 cost = amount * INITIAL_PRICE;
        uint256 excessPayment = 2 ether;
        
        uint256 balanceBefore = buyer1.balance;
        
        vm.prank(buyer1);
        trading.buyCredits{value: cost + excessPayment}(amount);
        
        uint256 balanceAfter = buyer1.balance;
        
        // Should only deduct the exact cost
        assertEq(balanceBefore - balanceAfter, cost);
    }
    
    function test_BuyCredits_MultipleTransactions() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(buyer1);
        trading.buyCredits{value: 5 ether}(100);
        
        vm.prank(buyer2);
        trading.buyCredits{value: 3 ether}(50);
        
        assertEq(trading.totalSold(), 150);
        assertEq(trading.creditBalances(buyer1), 100);
        assertEq(trading.creditBalances(buyer2), 50);
    }
    
    // ============================================
    // TRANSFER CREDITS TESTS
    // ============================================
    
    function test_TransferCredits_Success() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(producer1);
        vm.expectEmit(true, true, false, true);
        emit CreditsTransferred(producer1, recipient, 500);
        trading.transferCredits(recipient, 500);
        
        assertEq(trading.creditBalances(producer1), 500);
        assertEq(trading.creditBalances(recipient), 500);
    }
    
    function test_TransferCredits_RevertsIfZeroAddress() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(producer1);
        vm.expectRevert("Invalid recipient address");
        trading.transferCredits(address(0), 500);
    }
    
    function test_TransferCredits_RevertsIfInsufficientBalance() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(100);
        
        vm.prank(producer1);
        vm.expectRevert("Insufficient credit balance");
        trading.transferCredits(recipient, 101);
    }
    
    function test_TransferCredits_ChainedTransfers() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(producer1);
        trading.transferCredits(buyer1, 400);
        
        vm.prank(buyer1);
        trading.transferCredits(buyer2, 200);
        
        assertEq(trading.creditBalances(producer1), 600);
        assertEq(trading.creditBalances(buyer1), 200);
        assertEq(trading.creditBalances(buyer2), 200);
    }
    
    // ============================================
    // REDEEM CREDITS TESTS
    // ============================================
    
    function test_RedeemCredits_Success() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.expectEmit(true, false, false, true);
        emit CreditsRedeemed(producer1, 300);
        
        vm.prank(producer1);
        trading.redeemCredits(300);
        
        assertEq(trading.creditBalances(producer1), 700);
        assertEq(trading.totalRedeemeds(), 300);
    }
    
    function test_RedeemCredits_RevertsIfZeroAmount() public {
        vm.prank(buyer1);
        vm.expectRevert("Amount must be > 0");
        trading.redeemCredits(0);
    }
    
    function test_RedeemCredits_RevertsIfInsufficientBalance() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(100);
        
        vm.prank(producer1);
        vm.expectRevert("Insufficient balance");
        trading.redeemCredits(101);
    }
    
    function test_RedeemCredits_AccumulatesTotal() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(producer1);
        trading.redeemCredits(300);
        
        vm.prank(producer1);
        trading.redeemCredits(200);
        
        assertEq(trading.totalRedeemeds(), 500);
        assertEq(trading.creditBalances(producer1), 500);
    }
    
    // ============================================
    // PRICE UPDATE TESTS
    // ============================================
    
    function test_UpdatePrice_Success() public {
        uint256 newPrice = 0.02 ether;
        
        vm.expectEmit(false, false, false, true);
        emit PriceUpdated(newPrice);
        
        trading.updatePrice(newPrice);
        
        assertEq(trading.creditPrice(), newPrice);
    }
    
    function test_UpdatePrice_RevertsIfNotAdmin() public {
        vm.prank(buyer1);
        vm.expectRevert("EnergyCreditTrading: caller is not admin");
        trading.updatePrice(0.02 ether);
    }
    
    function test_UpdatePrice_RevertsIfZero() public {
        vm.expectRevert("New price must be > 0");
        trading.updatePrice(0);
    }
    
    function test_UpdatePrice_AffectsFuturePurchases() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        // Buy at initial price
        vm.prank(buyer1);
        trading.buyCredits{value: 1 ether}(100);
        
        // Update price
        uint256 newPrice = 0.02 ether;
        trading.updatePrice(newPrice);
        
        // Buy at new price
        uint256 amount = 50;
        uint256 newCost = amount * newPrice;
        
        vm.prank(buyer2);
        trading.buyCredits{value: newCost}(amount);
        
        assertEq(trading.creditBalances(buyer2), amount);
    }
    
    // ============================================
    // MARKET SUMMARY TESTS
    // ============================================
    
    function test_GetMarketSummary_ReturnsCorrectData() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(buyer1);
        trading.buyCredits{value: 5 ether}(100);
        
        vm.prank(buyer1);
        trading.redeemCredits(30);
        
        (uint256 price, uint256 supply, uint256 redeemed) = trading.getMarketSummary();
        
        assertEq(price, INITIAL_PRICE);
        assertEq(supply, 1000);
        assertEq(redeemed, 30);
    }
    
    // ============================================
    // INTEGRATION TESTS
    // ============================================
    
    function test_Integration_FullWorkflow() public {
        // 1. Register producers
        trading.registerProducer(producer1);
        trading.registerProducer(producer2);
        
        // 2. Producers mint credits
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(producer2);
        trading.mintCredits(500);
        
        assertEq(trading.totalSupplys(), 1500);
        
        // 3. Buyers purchase credits
        vm.prank(buyer1);
        trading.buyCredits{value: 5 ether}(100);
        
        vm.prank(buyer2);
        trading.buyCredits{value: 2 ether}(50);
        
        assertEq(trading.totalSold(), 150);
        
        // 4. Transfer credits
        vm.prank(buyer1);
        trading.transferCredits(recipient, 25);
        
        assertEq(trading.creditBalances(buyer1), 75);
        assertEq(trading.creditBalances(recipient), 25);
        
        // 5. Redeem credits
        vm.prank(buyer2);
        trading.redeemCredits(20);
        
        assertEq(trading.totalRedeemeds(), 20);
        
        // 6. Admin updates price
        trading.updatePrice(0.015 ether);
        
        // 7. Purchase at new price
        vm.prank(buyer1);
        trading.buyCredits{value: 1.5 ether}(100);
        
        assertEq(trading.creditBalances(buyer1), 175);
    }
    
    function test_Integration_MultipleProducersAndBuyers() public {
        // Register and mint from multiple producers
        trading.registerProducer(producer1);
        trading.registerProducer(producer2);
        
        vm.prank(producer1);
        trading.mintCredits(2000);
        
        vm.prank(producer2);
        trading.mintCredits(1500);
        
        // Multiple buyers purchase
        address[] memory buyers = new address[](3);
        buyers[0] = buyer1;
        buyers[1] = buyer2;
        buyers[2] = makeAddr("buyer3");
        vm.deal(buyers[2], 100 ether);
        
        for (uint i = 0; i < buyers.length; i++) {
            vm.prank(buyers[i]);
            trading.buyCredits{value: 2 ether}(100);
        }
        
        assertEq(trading.totalSold(), 300);
        
        // Verify individual balances
        for (uint i = 0; i < buyers.length; i++) {
            assertEq(trading.creditBalances(buyers[i]), 100);
        }
    }
    
    // ============================================
    // EDGE CASE TESTS
    // ============================================
    
    function test_EdgeCase_BuyExactAvailableSupply() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(100);
        
        vm.prank(buyer1);
        trading.buyCredits{value: 1 ether}(100);
        
        assertEq(trading.totalSold(), 100);
        assertEq(trading.totalSupplys(), 100);
    }
    
    function test_EdgeCase_TransferEntireBalance() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(1000);
        
        vm.prank(producer1);
        trading.transferCredits(buyer1, 1000);
        
        assertEq(trading.creditBalances(producer1), 0);
        assertEq(trading.creditBalances(buyer1), 1000);
    }
    
    function test_EdgeCase_RedeemEntireBalance() public {
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(500);
        
        vm.prank(producer1);
        trading.redeemCredits(500);
        
        assertEq(trading.creditBalances(producer1), 0);
        assertEq(trading.totalRedeemeds(), 500);
    }
    
    // ============================================
    // FUZZ TESTS
    // ============================================
    
    function testFuzz_MintCredits(uint256 amount) public {
        vm.assume(amount > 0 && amount < type(uint256).max / 2);
        
        trading.registerProducer(producer1);
        
        vm.prank(producer1);
        trading.mintCredits(amount);
        
        assertEq(trading.creditBalances(producer1), amount);
        assertEq(trading.totalSupplys(), amount);
    }
    
    function testFuzz_BuyCredits(uint256 amount) public {
        vm.assume(amount > 0 && amount <= 10000);
        
        trading.registerProducer(producer1);
        vm.prank(producer1);
        trading.mintCredits(amount);
        
        uint256 cost = amount * INITIAL_PRICE;
        vm.assume(cost <= 100 ether);
        
        vm.deal(buyer1, cost);
        vm.prank(buyer1);
        trading.buyCredits{value: cost}(amount);
        
        assertEq(trading.creditBalances(buyer1), amount);
    }
    
    function testFuzz_UpdatePrice(uint256 newPrice) public {
        vm.assume(newPrice > 0 && newPrice <= 1 ether);
        
        trading.updatePrice(newPrice);
        
        assertEq(trading.creditPrice(), newPrice);
    }
    
    // ============================================
    // RECEIVE FUNCTION TEST
    // ============================================
    
    function test_ReceiveEther() public {
        uint256 amount = 5 ether;
        
        (bool success,) = address(trading).call{value: amount}("");
        assertTrue(success);
        
        assertEq(address(trading).balance, amount);
    }
}
