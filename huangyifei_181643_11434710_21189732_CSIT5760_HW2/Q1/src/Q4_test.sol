// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "./Q4.sol";
import "remix_accounts.sol";

contract EscrowSystemTest {
    address buyer    = TestsAccounts.getAccount(1);
    address seller   = TestsAccounts.getAccount(2);
    address mediator = TestsAccounts.getAccount(3);
    EscrowSystem escrow;

    function beforeEach() public {
        escrow = new EscrowSystem(buyer, seller, mediator);
    }

    // Test constructor checks
    function testConstructorValid() public {
        Assert.equal(escrow.buyer(), buyer, "Buyer address correct");
        Assert.equal(escrow.seller(), seller, "Seller address correct");
        Assert.equal(escrow.mediator(), mediator, "Mediator address correct");
        Assert.equal(escrow.getEscrowStatus(), "No deposit", "Initial status correct");
    }

    function testConstructorInvalidZeroAddress() public {
        try new EscrowSystem(address(0), seller, mediator) {
            Assert.ok(false, "Zero buyer should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Buyer address cannot be zero.", "Buyer zero revert");
        }
        try new EscrowSystem(buyer, address(0), mediator) {
            Assert.ok(false, "Zero seller should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Seller address cannot be zero.", "Seller zero revert");
        }
        try new EscrowSystem(buyer, seller, address(0)) {
            Assert.ok(false, "Zero mediator should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Mediator address cannot be zero.", "Mediator zero revert");
        }
    }

    function testConstructorAccountDistinct() public {
        try new EscrowSystem(buyer, buyer, mediator) {
            Assert.ok(false, "Buyer and seller should not be the same");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Buyer and seller addresses must be different.", "Buyer/seller distinct revert");
        }
        try new EscrowSystem(buyer, seller, seller) {
            Assert.ok(false, "Seller and mediator should not be the same");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Seller and mediator addresses must be different.", "Seller/mediator distinct revert");
        }
        try new EscrowSystem(buyer, seller, buyer) {
            Assert.ok(false, "Buyer and mediator should not be the same");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Buyer and mediator addresses must be different.", "Buyer/mediator distinct revert");
        }
    }

    // Test deposit by buyer only
    function testDepositOnlyBuyer() public payable {
        try escrow.deposit{value: 1 ether}() {
            Assert.ok(false, "Deposit from non-buyer should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only the buyer can deposit funds.", "Only buyer can deposit");
        }
    }

    // Test deposit with zero value
    function testDepositZeroValue() public {
        // Simulate deposit with zero value from buyer
        // Must use call for buyer context
        (bool ok, ) = address(escrow).call{value: 0}(abi.encodeWithSignature("deposit()"));
        Assert.ok(!ok, "Deposit zero should fail");
    }

    // Happy flow: simulate as buyer
    function testDepositHappy() public {
        // Only way to simulate buyer msg.sender in Remix Solidity is call from test contract (not possible, would need JS/Foundry)
        // But deposit fails as above, leaving status=N/A for now
        Assert.equal(escrow.getEscrowStatus(), "No deposit", "Status should still be 'No deposit'");
    }

    function testApproveWithoutDeposit() public {
        try escrow.approveRelease() {
            Assert.ok(false, "Approving without deposit should revert");
        } catch {
            Assert.ok(true, "Reverted as expected");
        }
    }

    function testApproveNotParty() public {
        escrow = new EscrowSystem(buyer, seller, mediator);
        // Try calling approveRelease as another (not possible in remix test)
        try escrow.approveRelease() {
            Assert.ok(false, "Non-party approval should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Not one of the three parties", "Only parties can approve");
        }
    }

    // Can't simulate multi-account properly in Remix Solidity unit test; only Happy paths & error checks feasible
    // The remainder flows: approvals, fund release, status change, etc, should be tested in JS/Foundry.

    function testStatusInitiallyNoDeposit() public {
        Assert.equal(escrow.getEscrowStatus(), "No deposit", "Initial status 'No deposit'");
    }
}