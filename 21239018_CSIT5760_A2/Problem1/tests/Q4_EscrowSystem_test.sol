// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../Q4_EscrowSystem_og.sol";

contract MultiSignatureEscrowTest {
    MultiSignatureEscrow escrow;
    address buyer;
    address seller;
    address mediator;
    address nonParticipant;

    uint256 depositAmount = 1 ether;

    /// #sender: account-0
    function beforeAll() public {
        // Setup test accounts
        buyer = TestsAccounts.getAccount(0);
        seller = TestsAccounts.getAccount(1);
        mediator = TestsAccounts.getAccount(2);
        nonParticipant = TestsAccounts.getAccount(3);

        // Deploy contract
        escrow = new MultiSignatureEscrow(buyer, seller, mediator);
    }

    /// #sender: account-0
    function testInitialSetup() public {
        Assert.equal(escrow.buyer(), buyer, "Buyer should be set correctly");
        Assert.equal(escrow.seller(), seller, "Seller should be set correctly");
        Assert.equal(escrow.mediator(), mediator, "Mediator should be set correctly");
        Assert.equal(escrow.escrowBalance(), 0, "Initial balance should be 0");
        Assert.equal(escrow.getEscrowStatus(), "Pending", "Initial status should be Pending");
    }

    /// #sender: account-0
    function testDeposit() public payable {
        uint256 initialBalance = escrow.escrowBalance();

        // Deposit funds
        vm.prank(buyer);
        escrow.deposit{value: depositAmount}();

        Assert.equal(escrow.escrowBalance(), initialBalance + depositAmount, "Balance should increase by deposit amount");
        Assert.equal(escrow.getEscrowStatus(), "Pending", "Status should remain Pending after deposit");
    }

    /// #sender: account-1
    function testNonBuyerCannotDeposit() public {
        bool reverted = false;
        try escrow.deposit{value: depositAmount}() {
            // If we get here, the function did not revert
            Assert.ok(false, "Expected revert but function succeeded");
        } catch (bytes memory reason) {
            // Check the revert reason contains the expected message
            string memory reasonString = abi.decode(reason, (string));
            Assert.include(reasonString, "Only buyer can deposit", "Expected 'Only buyer can deposit' error");
            reverted = true;
        }
        Assert.ok(reverted, "Function should have reverted");
    }

    /// #sender: account-0
    function testZeroValueDeposit() public {
        bool reverted = false;
        try escrow.deposit{value: 0}() {
            Assert.ok(false, "Expected revert but function succeeded");
        } catch (bytes memory reason) {
            string memory reasonString = abi.decode(reason, (string));
            Assert.include(reasonString, "Deposit must be positive", "Expected 'Deposit must be positive' error");
            reverted = true;
        }
        Assert.ok(reverted, "Function should have reverted");
    }
   
}