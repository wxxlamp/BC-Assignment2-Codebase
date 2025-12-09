// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Test.sol";
import "../src/problem4.sol";   // 改成你的实际路径 / 文件名

contract ThreePartyEscrowSmartContractTest is Test {
    ThreePartyEscrowSmartContract public escrow;

    address buyer = address(1);
    address seller = address(2);
    address mediator = address(3);
    address attacker = address(4);

    uint256 depositAmount = 1 ether;

    function setUp() public {
        escrow = new ThreePartyEscrowSmartContract(buyer, seller, mediator);
    }

    // --------------------------------------------------
    // 1. Constructor tests
    // --------------------------------------------------

    function test_InitialState() public {
        assertEq(escrow.buyer(), buyer);
        assertEq(escrow.seller(), seller);
        assertEq(escrow.mediator(), mediator);

        assertEq(escrow.hasDeposited(), false);
        assertEq(escrow.approvalsCount(), 0);
        assertEq(escrow.fundsReleased(), false);
        assertEq(escrow.escrowAmount(), 0);
    }

    function test_RevertIfConstructorZeroAddress() public {
        vm.expectRevert("Buyer cannot be zero address");
        new ThreePartyEscrowSmartContract(address(0), seller, mediator);
    }

    function test_RevertIfParticipantsNotDistinct() public {
        vm.expectRevert("Participants must be distinct");
        new ThreePartyEscrowSmartContract(buyer, buyer, mediator);
    }

    // --------------------------------------------------
    // 2. deposit()
    // --------------------------------------------------

    function test_BuyerCanDeposit() public {
        vm.deal(buyer, 2 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        assertEq(escrow.escrowAmount(), depositAmount);
        assertTrue(escrow.hasDeposited());
    }

    function test_RevertIfNonBuyerDeposits() public {
        vm.deal(attacker, 1 ether);

        vm.prank(attacker);
        vm.expectRevert("Only buyer can deposit");
        escrow.deposit{value: depositAmount}();
    }

    function test_RevertIfDepositZero() public {
        vm.prank(buyer);
        vm.expectRevert("Deposit amount must be greater than zero");
        escrow.deposit{value: 0}();
    }

    function test_RevertIfDepositTwice() public {
        vm.deal(buyer, 2 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        vm.expectRevert("Deposit already made");
        escrow.deposit{value: depositAmount}();
    }

    // --------------------------------------------------
    // 3. approveRelease()
    // --------------------------------------------------

    function test_RevertIfApproveBeforeDeposit() public {
        vm.prank(buyer);
        vm.expectRevert("No funds deposited yet; cannot approve release");
        escrow.approveRelease();
    }

    function test_ParticipantsCanApprove() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        escrow.approveRelease();

        assertEq(escrow.approvalsCount(), 1);
        assertTrue(escrow.hasApproved(buyer));
    }

    function test_RevertIfNonParticipantApproves() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(attacker);
        vm.expectRevert("Unauthorized: Unauthorized user");
        escrow.approveRelease();
    }

    function test_RevertIfDoubleApprove() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(buyer);
        vm.expectRevert("Party has already approved");
        escrow.approveRelease();
    }

    // --------------------------------------------------
    // 4. Auto release on 2 approvals
    // --------------------------------------------------

    function test_AutoReleaseOnSecondApproval() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        uint256 sellerBefore = seller.balance;

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(mediator);
        escrow.approveRelease();

        assertTrue(escrow.fundsReleased());
        assertEq(escrow.escrowAmount(), 0);
        assertEq(seller.balance, sellerBefore + depositAmount);
    }

    // --------------------------------------------------
    // 5. finalizeRelease()
    // --------------------------------------------------

    function test_FinalizeReleaseAfterTwoApprovals() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(seller);
        escrow.approveRelease();

        assertTrue(escrow.fundsReleased());
    }

    function test_RevertFinalizeWithoutEnoughApprovals() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(mediator);
        vm.expectRevert("Not enough approvals to release");
        escrow.finalizeRelease();
    }

    function test_RevertIfFinalizeTwice() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(mediator);
        escrow.approveRelease();

        vm.prank(buyer);
        vm.expectRevert("Funds already released");
        escrow.finalizeRelease();
    }

    // --------------------------------------------------
    // 6. getEscrowStatus()
    // --------------------------------------------------

    function test_GetEscrowStatus_Pending() public view {
        string memory status = escrow.getEscrowStatus();
        assertEq(status, "Pending");
    }

    function test_GetEscrowStatus_Approved() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        escrow.approveRelease();

        string memory status = escrow.getEscrowStatus();
        assertEq(status, "Pending");
    }

    function test_GetEscrowStatus_FundsReleased() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        vm.prank(buyer);
        escrow.approveRelease();

        vm.prank(seller);
        escrow.approveRelease();

        string memory status = escrow.getEscrowStatus();
        assertEq(status, "Funds Released");
    }
}
