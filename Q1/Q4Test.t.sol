// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Test.sol";
import "../src/Q4.sol";

contract Q4Test is Test {
    MultiSignatureEscrow escrow;

    address buyer = address(0xA1);
    address seller = address(0xB1);
    address mediator = address(0xC1);

    function setUp() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        escrow = new MultiSignatureEscrow(buyer, seller, mediator);
    }

    function testDeposit() public {
        vm.prank(buyer);
        escrow.deposit{value: 0.5 ether}();
        assertEq(address(escrow).balance, 0.5 ether);
    }

    function testApproveRelease() public {
        vm.prank(buyer);
        escrow.deposit{value: 0.5 ether}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(seller);
        escrow.approveRelease();

        assertEq(escrow.approvals(), 2);
    }

    function testFinalizeRelease() public {
        vm.prank(buyer);
        escrow.deposit{value: 0.5 ether}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(mediator);
        escrow.approveRelease();

        uint256 sellerBefore = seller.balance;

        vm.prank(buyer);
        escrow.finalizeRelease();

        assertEq(seller.balance - sellerBefore, 0.5 ether);
        assertEq(address(escrow).balance, 0);
    }

    function testStatusFlow() public {
        assertEq(escrow.getEscrowStatus(), "Not funded");

        vm.prank(buyer);
        escrow.deposit{value: 0.5 ether}();
        assertEq(escrow.getEscrowStatus(), "Pending");

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(seller);
        escrow.approveRelease();
        assertEq(escrow.getEscrowStatus(), "Approved");

        vm.prank(mediator);
        escrow.finalizeRelease();
        assertEq(escrow.getEscrowStatus(), "Funds Released");
    }

    function testDoubleDeposit() public {
        vm.prank(buyer);
        escrow.deposit{value: 0.5 ether}();

        vm.prank(buyer);
        vm.expectRevert("Already funded");
        escrow.deposit{value: 0.5 ether}();
    }

}
