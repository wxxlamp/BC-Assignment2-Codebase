// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test} from "@forge-std/Test.sol";
import {MultiSigEscrow} from "./MultiSigEscrow.sol";

contract MultiSigEscrowTest is Test {
    MultiSigEscrow public escrow;

    address public buyer = address(0x1);
    address public seller = address(0x2);
    address public mediator = address(0x3);
    address public unauthorized = address(0x4);

    uint256 public constant DEPOSIT_AMOUNT = 1 ether;

    function setUp() public {
        vm.prank(buyer);
        escrow = new MultiSigEscrow(buyer, seller, mediator);
    }

    function test_Constructor() public view {
        assertEq(escrow.BUYER(), buyer);
        assertEq(escrow.SELLER(), seller);
        assertEq(escrow.MEDIATOR(), mediator);
        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.Pending));
        assertEq(escrow.approvalCount(), 0);
        assertEq(escrow.depositAmount(), 0);
    }

    function test_ConstructorRevertsWithZeroAddress() public {
        vm.expectRevert("Buyer cannot be zero address");
        vm.prank(buyer);
        new MultiSigEscrow(address(0), seller, mediator);

        vm.expectRevert("Seller cannot be zero address");
        vm.prank(buyer);
        new MultiSigEscrow(buyer, address(0), mediator);

        vm.expectRevert("Mediator cannot be zero address");
        vm.prank(buyer);
        new MultiSigEscrow(buyer, seller, address(0));
    }

    function test_ConstructorRevertsWithDuplicateAddresses() public {
        vm.expectRevert("All parties must be unique");
        vm.prank(buyer);
        new MultiSigEscrow(buyer, buyer, mediator);

        vm.expectRevert("All parties must be unique");
        vm.prank(buyer);
        new MultiSigEscrow(buyer, seller, buyer);

        vm.expectRevert("All parties must be unique");
        vm.prank(buyer);
        new MultiSigEscrow(buyer, seller, seller);
    }

    function test_Deposit() public {
        vm.deal(buyer, 2 ether);

        vm.expectEmit(true, true, true, true);
        emit DepositReceived(buyer, DEPOSIT_AMOUNT, block.timestamp);

        vm.startPrank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.stopPrank();

        assertEq(escrow.depositAmount(), DEPOSIT_AMOUNT);
        assertEq(buyer.balance, 1 ether);
        assertEq(address(escrow).balance, DEPOSIT_AMOUNT);
    }

    function test_DepositRevertsWithZeroAmount() public {
        vm.expectRevert("Deposit amount must be greater than zero");
        vm.prank(buyer);
        escrow.deposit{value: 0}();
    }

    function test_DepositRevertsWithUnauthorizedCaller() public {
        vm.deal(seller, DEPOSIT_AMOUNT);
        vm.expectRevert("Only buyer can call this function");
        vm.startPrank(seller);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.stopPrank();
    }

    function test_DepositRevertsWithDuplicateDeposit() public {
        vm.deal(buyer, 2 ether);

        vm.startPrank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();

        vm.expectRevert("Deposit already made");
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.stopPrank();
    }

    function test_ApproveRelease() public {
        _deposit();

        vm.expectEmit(true, true, true, true);
        emit ApprovalReceived(buyer, block.timestamp);

        vm.startPrank(buyer);
        escrow.approveRelease();
        vm.stopPrank();

        assertTrue(escrow.hasApproved(buyer));
        assertEq(escrow.approvalCount(), 1);
        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.Pending));
    }

    function test_ApproveReleaseRevertsWithUnauthorizedCaller() public {
        _deposit();

        vm.expectRevert("Only buyer, seller, or mediator can call this function");
        vm.prank(unauthorized);
        escrow.approveRelease();
    }

    function test_ApproveReleaseRevertsWithDuplicateApproval() public {
        _deposit();

        vm.startPrank(buyer);
        escrow.approveRelease();

        vm.expectRevert("You have already approved");
        escrow.approveRelease();
        vm.stopPrank();
    }

    function test_ApproveReleaseRevertsWithNoDeposit() public {
        vm.expectRevert("No deposit made yet");
        vm.prank(buyer);
        escrow.approveRelease();
    }

    function test_ConsensusRelease() public {
        _deposit();

        // First approval - buyer
        vm.startPrank(buyer);
        escrow.approveRelease();
        vm.stopPrank();

        // Second approval - seller
        vm.startPrank(seller);
        escrow.approveRelease();
        vm.stopPrank();

        // Verify state after 2 approvals
        assertTrue(escrow.hasApproved(buyer));
        assertTrue(escrow.hasApproved(seller));
        assertEq(escrow.approvalCount(), 2);

        // The finalizeRelease() is called automatically in approveRelease()
        // so we just verify the final state

        // Verify final state
        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.FundsReleased));
        assertEq(seller.balance, DEPOSIT_AMOUNT);
        assertEq(address(escrow).balance, 0);
    }

    function test_ConsensusReleaseWithMediatorAndBuyer() public {
        _deposit();

        vm.startPrank(buyer);
        escrow.approveRelease();
        vm.stopPrank();

        // Set up event expectation before the second approval
        vm.expectEmit(true, true, true, true);
        emit FundsReleased(seller, DEPOSIT_AMOUNT, block.timestamp);

        vm.startPrank(mediator);
        escrow.approveRelease();
        vm.stopPrank();

        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.FundsReleased));
        assertEq(seller.balance, DEPOSIT_AMOUNT);
    }

    function test_ConsensusReleaseWithSellerAndMediator() public {
        _deposit();

        vm.startPrank(seller);
        escrow.approveRelease();
        vm.stopPrank();

        // Set up event expectation before the second approval
        vm.expectEmit(true, true, true, true);
        emit FundsReleased(seller, DEPOSIT_AMOUNT, block.timestamp);

        vm.startPrank(mediator);
        escrow.approveRelease();
        vm.stopPrank();

        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.FundsReleased));
        assertEq(seller.balance, DEPOSIT_AMOUNT);
    }

    function test_ThreeApprovals() public {
        _deposit();

        vm.startPrank(buyer);
        escrow.approveRelease();
        vm.stopPrank();

        // Set up event expectation before the second approval
        vm.expectEmit(true, true, true, true);
        emit FundsReleased(seller, DEPOSIT_AMOUNT, block.timestamp);

        vm.startPrank(seller);
        escrow.approveRelease();
        vm.stopPrank();

        // Now in FundsReleased state (release happens automatically)
        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.FundsReleased));
        assertEq(seller.balance, DEPOSIT_AMOUNT);

        // Third approval should revert because contract is already released
        vm.expectRevert("Invalid state for this operation");
        vm.startPrank(mediator);
        escrow.approveRelease();
        vm.stopPrank();

        // Verify final state
        assertTrue(escrow.hasApproved(buyer));
        assertTrue(escrow.hasApproved(seller));
        assertFalse(escrow.hasApproved(mediator)); // Third approval failed
        assertEq(escrow.approvalCount(), 2); // Only 2 approvals were recorded
        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.FundsReleased));
    }

    function test_GetEscrowStatus() public {
        assertEq(escrow.getEscrowStatus(), "Pending");

        _deposit();
        assertEq(escrow.getEscrowStatus(), "Pending");

        vm.startPrank(buyer);
        escrow.approveRelease();
        vm.stopPrank();
        assertEq(escrow.getEscrowStatus(), "Pending"); // Still pending with 1 approval

        // Set up event expectation before the second approval
        vm.expectEmit(true, true, true, true);
        emit FundsReleased(seller, DEPOSIT_AMOUNT, block.timestamp);

        vm.startPrank(seller);
        escrow.approveRelease();
        vm.stopPrank();

        assertEq(escrow.getEscrowStatus(), "Funds Released"); // Released automatically after 2 approvals
    }

    function test_RevertIf_ReapprovalsAfterRelease() public {
        _deposit();

        vm.startPrank(buyer);
        escrow.approveRelease();
        vm.stopPrank();

        // The release should happen automatically
        vm.startPrank(seller);
        escrow.approveRelease();
        vm.stopPrank();

        // Contract should be in FundsReleased state automatically
        assertEq(uint256(escrow.currentState()), uint256(MultiSigEscrow.EscrowState.FundsReleased));

        // Further approvals should revert
        vm.expectRevert("Invalid state for this operation");
        vm.startPrank(mediator);
        escrow.approveRelease();
        vm.stopPrank();
    }

    function test_RevertIf_DepositAfterRelease() public {
        _deposit();

        vm.startPrank(buyer);
        escrow.approveRelease();
        vm.stopPrank();

        vm.startPrank(seller);
        escrow.approveRelease();
        vm.stopPrank();

        // Further deposits should revert
        vm.expectRevert("Invalid state for this operation");
        vm.startPrank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.stopPrank();
    }

    event DepositReceived(address indexed buyer, uint256 amount, uint256 timestamp);
    event ApprovalReceived(address indexed approver, uint256 timestamp);
    event FundsReleased(address indexed seller, uint256 amount, uint256 timestamp);

    function _deposit() internal {
        vm.deal(buyer, 2 ether);
        vm.startPrank(buyer);
        escrow.deposit{value: DEPOSIT_AMOUNT}();
        vm.stopPrank();
    }
}
