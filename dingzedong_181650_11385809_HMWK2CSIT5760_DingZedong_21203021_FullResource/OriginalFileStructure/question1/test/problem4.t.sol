// SPDX-License-Identifier: GPL-2.0-or-later
// author: Byron Ding

// Means 0.8.0 or later version of Solidity
pragma solidity ^0.8.0;

import { ThreePartyEscrowSmartContract } from "../src/problem4.sol";
import { Test } from "forge-std/Test.sol";
import { Vm } from "forge-std/Vm.sol";
import { console } from "forge-std/console.sol";

contract TestThreePartyEscrowSmartContract is Test {

    ThreePartyEscrowSmartContract escrowContract;

    address immutable BUYER = address(0x111);
    address immutable SELLER = address(0x112);
    address immutable MEDIATOR = address(0x113);
    address immutable UNAUTHORIZED = address(0x114);

    uint256 immutable DEPOSIT_AMOUNT = 1 ether;

    function setUp() public {
        escrowContract = new ThreePartyEscrowSmartContract(BUYER, SELLER, MEDIATOR);
    }

    // Test unauthorized user cannot approve release
    function testUnauthorizedApproveRelease() public {
        // Tell the Virtual Machine to act as the unauthorized user
        vm.startPrank(UNAUTHORIZED);

        // Expect a revert with the specific error message
        vm.expectRevert("Unauthorized: Unauthorized user");   

        // Try to approve release
        escrowContract.approveRelease();

        vm.stopPrank();
    }

    function testApproveReleaseWithoutDeposit() public {
        // Tell the Virtual Machine to act as the buyer
        vm.startPrank(BUYER);

        // Expect a revert with the specific error message
        vm.expectRevert("No funds deposited yet; cannot approve release");   

        // Try to approve release without deposit
        escrowContract.approveRelease();

        vm.stopPrank();
    }

    function testApproveReleaseWithFakeDeposit() public {
        // Tell the Virtual Machine to act as the buyer
        vm.startPrank(BUYER);
        // start record logs
        vm.recordLogs();
        

        bool depositSucceeded;
        // Expected revert
        // This should not pass
        try escrowContract.deposit{value: DEPOSIT_AMOUNT}() {
            depositSucceeded = false;
        } catch {
            depositSucceeded = true;
        }
        // Deposit funds
        assertTrue(depositSucceeded, "If the buyer has insufficient balance, deposit should fail");

        // event DepositEvent(address indexed buyer, uint256 amount);
        // Check logs
        Vm.Log[] memory depositeLog = vm.getRecordedLogs();
        // Success, so exists
        bool existDepositLog = false;
        for (uint i = 0; i < depositeLog.length; i++) {
            Vm.Log memory log = depositeLog[i];

            if (log.topics[0] == keccak256("DepositEvent(address,uint256)")) {
                // decode the log data
                // indexed parameter is in topics
                address logBuyer = address(uint160(uint256(log.topics[1])));
                uint256 logAmount = abi.decode(log.data, (uint256));
                assertEq(logBuyer, BUYER, "Log buyer address should match");
                assertEq(logAmount, DEPOSIT_AMOUNT, "Log deposit amount should match");
                existDepositLog = true;
                break;
            }
        }


        // Expect a revert with the specific error message
        vm.expectRevert("No funds deposited yet; cannot approve release");   
        // Try to approve release without deposit
        // Approve release
        escrowContract.approveRelease();

        vm.stopPrank();
    }

    function testFullFlow() public {
        // Give the buyer some ether
        vm.deal(BUYER, DEPOSIT_AMOUNT);
        // pending
        string memory escrowStatus = escrowContract.getEscrowStatus();
        assertEq(escrowStatus, "Pending", "Initial escrow status should be Pending");

        // Buyer deposits funds
        vm.startPrank(BUYER);
        // Record Events
        vm.recordLogs();
        escrowContract.deposit{value: DEPOSIT_AMOUNT}();

        // Check deposit event
        Vm.Log[] memory depositLogs = vm.getRecordedLogs();
        // Success, so exists
        bool existDepositLog = false;
        for (uint i = 0; i < depositLogs.length; i++) {
            Vm.Log memory log = depositLogs[i];
            if (log.topics[0] == keccak256("DepositEvent(address,uint256)")) {
                // decode the log data
                // indexed parameter is in topics
                address logBuyer = address(uint160(uint256(log.topics[1])));
                uint256 logAmount = abi.decode(log.data, (uint256));
                assertEq(logBuyer, BUYER, "Log buyer address should match");
                assertEq(logAmount, DEPOSIT_AMOUNT, "Log deposit amount should match");
                existDepositLog = true;
                break;
            }
        }
        assertTrue(existDepositLog, "Deposit event should be emitted");
        vm.stopPrank();

        // pending
        escrowStatus = escrowContract.getEscrowStatus();
        assertEq(escrowStatus, "Pending", "Initial escrow status should be Pending");

        // Buyer approves release
        vm.startPrank(BUYER);
        vm.recordLogs();
        escrowContract.approveRelease();
        // ApproveEvent(address indexed approver, string role);
        // Check approve event
        Vm.Log[] memory approveLogs = vm.getRecordedLogs();
        // Success, so exists
        bool existApproveLog = false;
        console.log("approveLogs.length:", approveLogs.length);
        for (uint i = 0; i < approveLogs.length; i++) {
            Vm.Log memory log = approveLogs[i];
            if (log.topics[0] == keccak256("ApproveEvent(address,string)")) {
                // decode the log data
                // indexed parameter is in topics
                address logApprover = address(uint160(uint256(log.topics[1])));
                string memory logRole = abi.decode(log.data, (string));
                assertEq(logApprover, BUYER, "Log approver address should match");
                assertEq(logRole, "Buyer", "Log role should match");
                existApproveLog = true;
                break;
            }
        }
        assertTrue(existApproveLog, "Approve event should be emitted");
        vm.stopPrank();

        // pending
        escrowStatus = escrowContract.getEscrowStatus();
        assertEq(escrowStatus, "Pending", "Initial escrow status should be Pending");

        // Seller approves release
        vm.prank(SELLER);
        vm.recordLogs();
        // APPROVE ACTION
        escrowContract.approveRelease();
        // ApprovalEvent(address indexed approver, string role);
        // and
        // FundsReleasedEvent(address indexed seller, uint256 amount);
        // Check approve event
        approveLogs = vm.getRecordedLogs();
        // Success, so exists
        existApproveLog = false;
        bool existFundsReleasedLog = false;
        for (uint i = 0; i < approveLogs.length; i++) {
            Vm.Log memory log = approveLogs[i];
            if (log.topics[0] == keccak256("ApproveEvent(address,string)")) {
                // decode the log data
                // indexed parameter is in topics
                address logSeller = address(uint160(uint256(log.topics[1])));
                string memory logRole = abi.decode(log.data, (string));
                assertEq(logSeller, SELLER, "Log seller address should match");
                assertEq(logRole, "Seller", "Log role should match");
                existApproveLog = true;
            } else if (log.topics[0] == keccak256("FundsReleasedEvent(address,uint256)")) {
                // decode the log data
                // indexed parameter is in topics
                address logSeller = address(uint160(uint256(log.topics[1])));
                uint256 logAmount = abi.decode(log.data, (uint256));
                assertEq(logSeller, SELLER, "Log seller address should match");
                assertEq(logAmount, DEPOSIT_AMOUNT, "Log released amount should match");
                existFundsReleasedLog = true;
            }

            if (existApproveLog && existFundsReleasedLog) {
                break;
            }
        }
        assertTrue(existApproveLog, "Approve event should be emitted");
        assertTrue(existFundsReleasedLog, "FundsReleased event should be emitted");

        // this time The contract release the funds to the seller
        escrowStatus = escrowContract.getEscrowStatus();
        assertEq(escrowStatus, "Funds Released", "Escrow status should be FundsReleased after 2 approvals");

        // Mediator approves release
        vm.startPrank(MEDIATOR);
        vm.recordLogs();
        escrowContract.approveRelease();

        // Check approve event
        // check ReleaseEvent is not emitted again
        approveLogs = vm.getRecordedLogs();
        // Success, so exists
        existApproveLog = false;
        existFundsReleasedLog = false;
        for (uint i = 0; i < approveLogs.length; i++) {
            Vm.Log memory log = approveLogs[i];
            if (log.topics[0] == keccak256("ApproveEvent(address,string)")) {
                // decode the log data
                // indexed parameter is in topics
                address logMediator = address(uint160(uint256(log.topics[1])));
                string memory logRole = abi.decode(log.data, (string));
                assertEq(logMediator, MEDIATOR, "Log mediator address should match");
                assertEq(logRole, "Mediator", "Log role should match");
                existApproveLog = true; 
            } else if (log.topics[0] == keccak256("FundsReleasedEvent(address,uint256)")) {
                existFundsReleasedLog = true;
            }
        }
        assertTrue(existApproveLog, "Approve event should be emitted");
        assertFalse(existFundsReleasedLog, "FundsReleased event should NOT be emitted again");
        vm.stopPrank();

        // Finally check the balances
        uint256 sellerBalance = SELLER.balance;
        // Check that the seller received the funds
        assertEq(sellerBalance, DEPOSIT_AMOUNT, "Seller should receive the deposited amount");
        uint256 buyerBalance = BUYER.balance;
        // Check that the buyer's balance is reduced
        assertEq(buyerBalance, 0, "Buyer's balance should be zero after deposit");
    }
}
