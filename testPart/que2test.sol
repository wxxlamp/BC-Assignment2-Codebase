// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "./que2.sol";

contract CreditEnergyTest is Test {
    CreditEnergy credit;
    address admin = address(0xA11CE);
    address producer = address(0xBEEF);
    address user = address(0xCAFE);

    function setUp() public {
        vm.prank(admin);
        credit = new CreditEnergy{value: 1 ether}(1e16); // 0.01 ETH per credit

        vm.prank(admin);
        credit.registerProducer(producer);
    }

    // ------------------------------------------------------------
    // PRODUCER TESTS
    // ------------------------------------------------------------

    function testMintCredits() external {
        vm.prank(producer);
        credit.mintCredits(100);

        assertEq(credit.balances(producer), 100);
        assertEq(credit.totalSupply(), 100);
    }

    function testMintCreditsFails_NotProducer() external {
        vm.expectRevert("Not a producer");
        credit.mintCredits(10);
    }

    // ------------------------------------------------------------
    // BUY CREDITS
    // ------------------------------------------------------------

    function testBuyCreditsExactPayment() external {
        uint256 amount = 10;
        uint256 cost = amount * credit.pricePerCredit();

        vm.prank(user);
        credit.buyCredits{value: cost}(amount);

        assertEq(credit.balances(user), amount);
        assertEq(credit.totalSupply(), amount);
    }

    function testBuyCreditsRefundsOverpayment() external {
        uint256 cost = 1e16; // 1 credit
        vm.deal(user, 1 ether);

        vm.prank(user);
        credit.buyCredits{value: 1 ether}(1);

        // user should get refunded 1e18 - 1e16
        assertEq(user.balance, 1 ether - cost);
    }

    function testBuyCreditsFailInsufficientETH() external {
        vm.expectRevert("Insufficient ETH sent");

        vm.prank(user);
        credit.buyCredits{value: 1e15}(10); // required 0.1 ETH
    }

    // ------------------------------------------------------------
    // TRANSFER
    // ------------------------------------------------------------

    function testTransferCredits() external {
        vm.startPrank(user);
        credit.buyCredits{value: 1e16}(1);
        credit.transferCredits(producer, 1);
        vm.stopPrank();

        assertEq(credit.balances(producer), 1);
        assertEq(credit.balances(user), 0);
    }

    // ------------------------------------------------------------
    // REDEEM
    // ------------------------------------------------------------

    function testRedeemCredits() external {
        vm.prank(user);
        credit.buyCredits{value: 1e16}(1);

        vm.prank(user);
        credit.redeemCredits(1);

        assertEq(credit.balances(user), 0);
        assertEq(credit.totalSupply(), 0);
        assertEq(credit.totalRedeemed(), 1);
    }

    // ------------------------------------------------------------
    // ADMIN WITHDRAW
    // ------------------------------------------------------------

    function testAdminWithdraw() external {
        vm.prank(user);
        credit.buyCredits{value: 1e16}(1);

        uint256 before = admin.balance;

        vm.prank(admin);
        credit.withdrawETH(1e16);

        assertEq(admin.balance, before + 1e16);
    }

    function testAdminWithdrawFail_NotAdmin() external {
        vm.expectRevert("Only admin");

        credit.withdrawETH(1e16);
    }
}
