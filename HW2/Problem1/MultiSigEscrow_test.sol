// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/MultiSigEscrow.sol";

contract MultiSigEscrowTest {
    MultiSigEscrow escrow;

    address buyer;
    address seller;
    address mediator;

    /// Runs once before all tests
    function beforeAll() public {
        // In these tests:
        // - buyer is this test contract, so we are a participant.
        // - seller and mediator are dummy addresses.
        buyer = address(this);
        seller = address(0x1);
        mediator = address(0x2);
    }

    /// Fresh escrow before each test
    function beforeEach() public {
        escrow = new MultiSigEscrow(buyer, seller, mediator);
    }

    function testConstructorSetsRolesAndParticipants() public {
        Assert.equal(escrow.buyer(), buyer, "Buyer mismatch");
        Assert.equal(escrow.seller(), seller, "Seller mismatch");
        Assert.equal(escrow.mediator(), mediator, "Mediator mismatch");

        Assert.ok(escrow.isParticipant(buyer), "Buyer should be participant");
        Assert.ok(escrow.isParticipant(seller), "Seller should be participant");
        Assert.ok(escrow.isParticipant(mediator), "Mediator should be participant");

        string memory status = escrow.getEscrowStatus();
        Assert.equal(status, "Pending", "Initial status should be Pending");
    }

    function testDepositByBuyerWithZeroValueReverts() public {
        // Calling deposit() with 0 value should fail because of
        // require(msg.value > 0, "No ETH sent");
        (bool success, ) = address(escrow).call(
            abi.encodeWithSignature("deposit()")
        );
        Assert.ok(!success, "deposit with 0 ETH should fail");
    }

    function testDepositFromNonBuyerReverts() public {
        // New escrow where buyer is NOT this contract
        MultiSigEscrow otherEscrow = new MultiSigEscrow(
            address(0xAAA1),
            seller,
            mediator
        );

        // Even with 0 value, this should fail the "Only buyer can deposit" check
        (bool success, ) = address(otherEscrow).call(
            abi.encodeWithSignature("deposit()")
        );
        Assert.ok(!success, "deposit by non-buyer should fail");
    }

    function testApproveReleaseWithoutDepositReverts() public {
        // We are a participant (buyer), but deposited == false
        (bool success, ) = address(escrow).call(
            abi.encodeWithSignature("approveRelease()")
        );
        // Should fail "No active escrow"
        Assert.ok(!success, "approveRelease without deposit should fail");
    }

    function testApproveReleaseFromNonParticipantReverts() public {
        // Escrow where none of the participants is this contract
        MultiSigEscrow otherEscrow = new MultiSigEscrow(
            address(0xAAA1),
            address(0xAAA2),
            address(0xAAA3)
        );

        (bool success, ) = address(otherEscrow).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.ok(!success, "approveRelease from non-participant should fail");
    }

    function testFinalizeReleaseWithoutDepositReverts() public {
        // No deposit, no approvals
        (bool success, ) = address(escrow).call(
            abi.encodeWithSignature("finalizeRelease()")
        );
        // Should fail "No active escrow"
        Assert.ok(!success, "finalizeRelease without deposit should fail");
    }

    function testGetEscrowStatusInitialIsPending() public {
        string memory s1 = escrow.getEscrowStatus();
        Assert.equal(s1, "Pending", "Initial status should be Pending");
    }

    // Allow this contract to receive ETH if ever needed (not strictly used here)
    receive() external payable {}
}