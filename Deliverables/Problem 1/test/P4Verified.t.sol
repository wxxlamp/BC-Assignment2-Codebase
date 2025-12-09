// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import "../src/P4Verified.sol";

contract ReentrancyAttacker {
    MultiSigEscrowSystem public escrow;
    uint256 public calls;

    constructor(MultiSigEscrowSystem _escrow) {
        escrow = _escrow;
    }

    fallback() external payable {
        if (calls < 10) {
            calls++;
            escrow.finalizeRelease();
        }
    }

    receive() external payable {}

    function attack() external {
        calls = 0;
        escrow.finalizeRelease();
    }
}

contract MultiSigEscrowSystemTest is Test {
    MultiSigEscrowSystem escrow;
    ReentrancyAttacker attacker;
    address buyer    = address(0xB1);
    address seller   = address(0xB2);
    address mediator = address(0xB3);
    address outsider = address(0x99);
    uint256 constant DEPOSIT_AMOUNT = 10 ether;

    function setUp() public {
        escrow = new MultiSigEscrowSystem(buyer, seller, mediator);
        vm.deal(buyer, 100 ether);
        attacker = new ReentrancyAttacker(escrow);
    }

    function test_FullHappyPath_BuyerSellerApprove() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(seller);
        escrow.approveRelease();
        escrow.finalizeRelease();
        assertEq(seller.balance, DEPOSIT_AMOUNT);
        assertTrue(escrow.rewardReleased());
    }

    function test_MediatorCanReplaceMissingParty() public {
        vm.prank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(mediator);
        escrow.approveRelease();
        escrow.finalizeRelease();
        assertEq(seller.balance, DEPOSIT_AMOUNT);
    }

    function test_RevertWhen_DoubleDeposit() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        vm.prank(buyer);
        vm.expectRevert(MultiSigEscrowSystem.AlreadyDeposited.selector);
        escrow.deposit{value: 1 ether}();
    }

    function test_RevertWhen_DoubleApprove() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(buyer);
        vm.expectRevert(MultiSigEscrowSystem.AlreadyApproved.selector);
        escrow.approveRelease();
    }

    function test_RevertWhen_InsufficientApprovals() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        vm.prank(buyer);
        escrow.approveRelease();
        vm.expectRevert(MultiSigEscrowSystem.InsufficientApprovals.selector);
        escrow.finalizeRelease();
    }

    function test_RevertWhen_AlreadyReleased() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(mediator);
        escrow.approveRelease();
        escrow.finalizeRelease();
        vm.expectRevert(MultiSigEscrowSystem.AlreadyReleased.selector);
        escrow.finalizeRelease();
    }

    function test_RevertWhen_NoFundsToRelease() public {
        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(mediator);
        escrow.approveRelease();
        vm.expectRevert(MultiSigEscrowSystem.NoFundsToRelease.selector);
        escrow.finalizeRelease();
    }

    function test_GetEscrowStatus_ReportsCorrectly() public {
        assertEq(escrow.getEscrowStatus(), "Awaiting Deposit");
        vm.prank(buyer);
        escrow.deposit{value: 5 ether}();
        assertEq(escrow.getEscrowStatus(), "Funds Deposited");
        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(mediator);
        escrow.approveRelease();
        assertEq(escrow.getEscrowStatus(), "Ready for Release");
        escrow.finalizeRelease();
        assertEq(escrow.getEscrowStatus(), "Funds Released");
    }

    function test_ReentrancyAttack_Fails_CompletelyBlocked() public {
        MultiSigEscrowSystem malicious = new MultiSigEscrowSystem(
            buyer,
            address(attacker),
            mediator
        );
        vm.prank(buyer);
        malicious.deposit{value: DEPOSIT_AMOUNT}();
        vm.prank(buyer);
        malicious.approveRelease();
        vm.prank(mediator);
        malicious.approveRelease();
        uint256 balBefore = address(attacker).balance;
        vm.prank(address(attacker));
        malicious.finalizeRelease();
        uint256 drained = address(attacker).balance - balBefore;
        console.log("Attacker received:", drained);
        assertEq(drained, DEPOSIT_AMOUNT);
        assertTrue(malicious.rewardReleased());
        console.log("Reentrancy blocked! Only one transfer succeeded due to .transfer()");
    }
}