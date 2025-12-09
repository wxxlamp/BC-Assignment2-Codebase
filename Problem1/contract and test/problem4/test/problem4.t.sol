// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/problem4.sol";

contract EscrowTest is Test {
    Escrow public escrow;

    address public buyer    = address(0xB0B);
    address public seller   = address(0xC0C);
    address public mediator = address(0xD0D);

    uint256 public constant DEPOSIT_AMOUNT = 1 ether;

    // 重新声明事件用于 expectEmit（签名要和 Escrow 里的完全一致）
    event Deposited(address indexed buyer, uint256 amount);
    event Approved(address indexed by, uint8 totalApprovals);
    event Released(address indexed to, uint256 amount);

    function setUp() public {
        escrow = new Escrow(buyer, seller, mediator);

        vm.deal(buyer, 10 ether);
        vm.deal(seller, 1 ether);
        vm.deal(mediator, 1 ether);
    }

    function testConstructorInitialState() public view{
        assertEq(escrow.buyers(), buyer);
        assertEq(escrow.sellers(), seller);
        assertEq(escrow.mediators(), mediator);
        assertEq(uint8(escrow.state()), uint8(Escrow.EscrowStatus.Pending));
        assertEq(escrow.escrowBalance(), 0);
        assertEq(escrow.released(), false);
    }

    function testDepositByBuyerOnlyOnce() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        assertEq(address(escrow).balance, DEPOSIT_AMOUNT);
        assertEq(escrow.escrowBalance(), DEPOSIT_AMOUNT);
        assertEq(escrow.getEscrowStatus(), "Pending");

        vm.expectRevert(bytes("Deposit already made"));
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        vm.expectRevert(bytes("Only buyer can deposit funds"));
        vm.prank(seller);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
    }

    function testDepositEmitsEvent() public {
        vm.prank(buyer);
        vm.expectEmit(true, false, false, true, address(escrow));
        emit Deposited(buyer, DEPOSIT_AMOUNT);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
    }

    // function testApproveReleaseParticipantsAndOnlyOnce() public {
    //     vm.prank(buyer);
    //     escrow.deposit{value: DEPOSIT_AMOUNT}();

    //     vm.prank(buyer);
    //     escrow.approveRelease();
    //     assertTrue(escrow.hasApproved(buyer));
    //     assertEq(escrow.totalApprovals(), 1);

    //     vm.expectRevert(bytes("Already approved"));
    //     vm.prank(buyer);
    //     escrow.approveRelease();

    //     // seller approve
    //     vm.prank(seller);
    //     escrow.approveRelease();
    //     assertTrue(escrow.hasApproved(seller));
    //     assertEq(escrow.totalApprovals(), 2);

    //     // mediator approve
    //     vm.prank(mediator);
    //     escrow.approveRelease();
    //     assertTrue(escrow.hasApproved(mediator));
    //     assertEq(escrow.totalApprovals(), 3);
    // }

    function testApproveReleaseParticipantsAndOnlyOnce() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.prank(buyer);
        escrow.approveRelease();
        assertTrue(escrow.hasApproved(buyer));
        assertEq(escrow.totalApprovals(), 1);

        vm.expectRevert(bytes("Already approved"));
        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(seller);
        escrow.approveRelease();
        assertTrue(escrow.hasApproved(seller));
        assertEq(escrow.totalApprovals(), 2);

        assertEq(uint8(escrow.state()), uint8(Escrow.EscrowStatus.Approved));

        vm.expectRevert(bytes("Escrow not pending"));
        vm.prank(mediator);
        escrow.approveRelease();
    }


    function testStateBecomesApprovedAfterTwoApprovals() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        vm.prank(buyer);
        escrow.approveRelease();
        assertEq(escrow.getEscrowStatus(), "Pending");

        vm.prank(seller);
        escrow.approveRelease();
        assertEq(escrow.getEscrowStatus(), "Approved");
        assertEq(uint8(escrow.state()), uint8(Escrow.EscrowStatus.Approved));
    }

    function testApproveReleaseEmitsEvent() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        vm.prank(buyer);
        vm.expectEmit(true, false, false, true, address(escrow));
        emit Approved(buyer, 1);
        escrow.approveRelease();
    }

    function testFinalizeReleaseFailedThenFixedTrace() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        vm.expectRevert(bytes("Escrow: need at least two approvals"));
        vm.prank(buyer);
        escrow.finalizeRelease();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(seller);
        escrow.approveRelease();

        uint256 sellerBalanceBefore = seller.balance;

        vm.prank(mediator); 
        escrow.finalizeRelease();

        uint256 sellerBalanceAfter = seller.balance;

        assertEq(sellerBalanceAfter - sellerBalanceBefore, DEPOSIT_AMOUNT);
        assertEq(escrow.escrowBalance(), 0);
        assertTrue(escrow.released());
        assertEq(escrow.getEscrowStatus(), "Funds Released");
    }

    function testFinalizeReleaseEmitsEvent() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(seller);
        escrow.approveRelease();

        vm.expectEmit(true, false, false, true, address(escrow));
        emit Released(seller, DEPOSIT_AMOUNT);

        vm.prank(mediator);
        escrow.finalizeRelease();
    }

    function testCannotFinalizeTwiceOrAfterReleased() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(seller);
        escrow.approveRelease();

        vm.prank(mediator);
        escrow.finalizeRelease();

        vm.expectRevert(bytes("Escrow: funds have already been released"));
        vm.prank(mediator);
        escrow.finalizeRelease();
    }

    function testGetEscrowStatusStrings() public {
        assertEq(escrow.getEscrowStatus(), "Pending");

        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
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

    function testNonParticipantCannotApproveOrFinalize() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        address attacker = address(0xAAAA);
        vm.deal(attacker, 1 ether);

        vm.expectRevert(bytes("Only participants"));
        vm.prank(attacker);
        escrow.approveRelease();

        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(seller);
        escrow.approveRelease();

        vm.expectRevert(bytes("Only participants"));
        vm.prank(attacker);
        escrow.finalizeRelease();
    }

    function testCannotApproveOrFinalizeWithoutDeposit() public {
        vm.expectRevert(bytes("No funds deposited"));
        vm.prank(buyer);
        escrow.approveRelease();

        vm.expectRevert(bytes("No funds deposited"));
        vm.prank(seller);
        escrow.approveRelease();

        vm.expectRevert(bytes("Escrow: need at least two approvals"));
        vm.prank(mediator);
        escrow.finalizeRelease();
    }
}
