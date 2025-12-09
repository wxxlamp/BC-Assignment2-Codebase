// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "./que2.sol";

contract EscrowThreePartyTest is Test {
    EscrowThreeParty escrow;

    address buyer = address(0xB1);
    address seller = address(0xS1);
    address mediator = address(0xM1);

    function setUp() public {
        escrow = new EscrowThreeParty(buyer, seller, mediator);
        vm.deal(buyer, 10 ether);
        vm.deal(address(this), 10 ether);
    }

    function testDepositWorks() public {
        vm.prank(buyer);
        escrow.deposit{value: 5 ether}();

        assertEq(escrow.escrowBalance(), 5 ether);
    }

    function testDepositOnlyBuyer() public {
        vm.expectRevert("Only buyer can deposit");
        vm.prank(seller);
        escrow.deposit{value: 1 ether}();
    }

    function testApproveRelease() public {
        vm.prank(buyer);
        escrow.deposit{value: 5 ether}();

        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(seller);
        escrow.approveRelease();

        assertEq(escrow.approvalsCount(), 2);
    }

    function testCannotDoubleApprove() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.expectRevert("Already approved");
        vm.prank(buyer);
        escrow.approveRelease();
    }

    function testFinalizeRelease() public {
        vm.prank(buyer);
        escrow.deposit{value: 5 ether}();

        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(mediator);
        escrow.approveRelease();

        uint256 before = seller.balance;

        vm.prank(buyer);
        escrow.finalizeRelease();

        assertEq(seller.balance, before + 5 ether);
        assertEq(escrow.escrowBalance(), 0);
        assertTrue(escrow.fundsReleased());
    }

    function testFinalizeNeedsTwoApprovals() public {
        vm.prank(buyer);
        escrow.deposit{value: 5 ether}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.expectRevert("Insufficient approvals");
        escrow.finalizeRelease();
    }

    function testRevertsOnETHDirectSend() public {
        vm.expectRevert("Use deposit()");
        (bool ok,) = address(escrow).call{value: 1 ether}("");
        assertFalse(ok);
    }
}
