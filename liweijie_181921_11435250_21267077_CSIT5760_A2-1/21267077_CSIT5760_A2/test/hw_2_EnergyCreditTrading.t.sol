// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.21; 
import {Test} from "forge-std/Test.sol";
import {EnergyCreditTradingPlatform} from "../src/hw_2_EnergyCreditTrading.sol";

contract EnergyCreditTradingPlatformTest is Test {
    EnergyCreditTradingPlatform public platform;
    address admin;
    address producer;
    address customer1;
    address customer2;

    function setUp() public {
        admin = address(0x1);
        producer = address(0x2);
        customer1 = address(0x3);
        customer2 = address(0x4);

        vm.prank(admin);
        platform = new EnergyCreditTradingPlatform(100);
    }

    function test_AdminCanRegisterProducer() public {
        vm.prank(admin);
        platform.registerProducer(producer);
        assertTrue(platform.isProducer(producer), "Producer should be registered");
    }

    function test_NonAdminCannotRegisterProducer() public {
        vm.prank(customer1);
        vm.expectRevert("Only Admin can register producer.");
        platform.registerProducer(producer);
    }

    function test_SetPriceByAdmin() public {
        vm.prank(admin);
        platform.setPrice(200);
        assertEq(platform.getPrice(), 200, "Price should be updated to 200");
    }

    function test_NonAdminCannotSetPrice() public {
        vm.prank(customer1);
        vm.expectRevert("Only Admin can set Price.");
        platform.setPrice(50);
    }

    function test_MintCreditsByProducer() public {
        vm.startPrank(admin);
        platform.registerProducer(producer);
        vm.stopPrank();

        vm.prank(producer);
        platform.mintCredits(50);
        assertEq(platform.getCreditsBalance(producer), 50, "Producer should have 50 credits");
    }

    function testFuzz_MintCredits(uint256 amount) public {
        vm.assume(amount > 0 && amount < 1000);
        vm.startPrank(admin);
        platform.registerProducer(producer);
        vm.stopPrank();

        vm.prank(producer);
        platform.mintCredits(amount);
        assertEq(platform.getCreditsBalance(producer), amount, "Producer credits mismatch");
    }
    function test_FullLifecycle() public {
        // Step 1: Admin registers producer
        vm.prank(admin);
        platform.registerProducer(producer);

        // Step 2: Producer mints credits
        vm.prank(producer);
        platform.mintCredits(30);
        assertEq(platform.getCreditsBalance(producer), 30);

        // Step 3: Customer1 buys credits
        vm.deal(customer1, 3000); // 给 customer1 一些 ETH
        vm.prank(customer1);
        platform.buyCredits{value: 2000}(20);
        assertEq(platform.getCreditsBalance(customer1), 20, "Customer1 should own 20 credits");
        assertEq(platform.getCreditsBalance(producer), 10, "Producer should have 10 credits left");

        // Step 4: Customer1 transfers credits to Customer2
        vm.prank(customer1);
        platform.transferCredits(customer2, 5);
        assertEq(platform.getCreditsBalance(customer2), 5, "Customer2 should own 5 credits");
        assertEq(platform.getCreditsBalance(customer1), 15, "Customer1 should have 15 credits left");

        // Step 5: Customer2 redeems credits
        vm.prank(customer2);
        platform.redeemCredits(5);
        assertEq(platform.getCreditsBalance(customer2), 0, "Customer2 should have 0 credits after redeem");
        assertEq(platform.getTotalRedeemCredits(), 5, "Total redeem credits should be 5");

        // Step 6: Market summary
        (uint256 price, uint256 totalCredits, uint256 totalRedeemCredits) = platform.getMarketSummary();
        assertEq(price, 100, "Price should be 100");
        assertEq(totalCredits, 25, "Total credits should be 25 after redeem");
        assertEq(totalRedeemCredits, 5, "Total redeem credits should be 5");
    }
}
