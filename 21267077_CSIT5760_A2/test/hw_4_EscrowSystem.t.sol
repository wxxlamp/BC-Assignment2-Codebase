// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.21; 

import {Test} from "forge-std/Test.sol";
import {EscrowSystem} from "../src/hw_4_EscrowSystem.sol";

contract EscrowSystemTest is Test {
    EscrowSystem public escrow;
    address buyer;
    address seller;
    address mediator;

    function setUp() public {
        buyer = address(0x1);
        seller = address(0x2);
        mediator = address(0x3);

        escrow = new EscrowSystem(buyer, seller, mediator);
    }

    function test_DepositByBuyer() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();

        assertEq(escrow.getEscrowDeposit(), 1 ether, "Deposit should be 1 ether");
        assertEq(escrow.getEscrowStatus(), "Pending", "Status should remain Pending after deposit");
    }

    function test_DepositByNonBuyerFails() public {
        vm.deal(seller, 1 ether);
        vm.prank(seller);
        vm.expectRevert("Only buyer can deposit.");
        escrow.deposit{value: 1 ether}();
    }

    function test_ApproveReleaseByBuyer() public {
        vm.prank(buyer);
        escrow.approveRelease();
        assertTrue(escrow.getApprove(buyer), "Buyer should have approved");
        assertEq(escrow.getApproveCount(), 1, "Approve count should be 1");
    }

    function testFuzz_Deposit(uint256 amount) public {
        vm.assume(amount > 0 && amount < 10 ether);
        vm.deal(buyer, amount);
        vm.prank(buyer);
        escrow.deposit{value: amount}();
        assertEq(escrow.getEscrowDeposit(), amount, "Escrow deposit mismatch");
    }

    function test_FullEscrowLifecycle() public {
        // Step 1: Buyer deposits
        vm.deal(buyer, 5 ether);
        vm.prank(buyer);
        escrow.deposit{value: 5 ether}();
        assertEq(escrow.getEscrowDeposit(), 5 ether);

        // Step 2: Buyer approves
        vm.prank(buyer);
        escrow.approveRelease();

        // Step 3: Seller approves
        vm.prank(seller);
        escrow.approveRelease();
        assertEq(escrow.getEscrowStatus(), "Approved", "Status should be Approved after two approvals");

        // Step 4: Finalize release
        uint256 beforeBalance = seller.balance;
        vm.prank(mediator);
        escrow.finalizeRelease();
        uint256 afterBalance = seller.balance;

        assertEq(afterBalance - beforeBalance, 5 ether, "Seller should receive escrow funds");
        assertTrue(escrow.isFundsReleased(), "Funds should be marked as released");
        assertEq(escrow.getEscrowStatus(), "Funds Released", "Status should be Funds Released");
    }
}
