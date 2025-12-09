// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

import "remix_tests.sol";
// Ensure this matches your filename exactly
import "./Q4_MultiSigEscrow.sol"; 

contract MultiSigTest {
    MultiSigEscrow escrow;
    
    // Set roles: Test contract is Buyer, others are dummy addresses
    address buyer = address(this);
    address seller = address(0x2);
    address mediator = address(0x3);

    function beforeAll() public {
        // Deploy contract
        escrow = new MultiSigEscrow(buyer, seller, mediator);
    }

    // Test 1: Verify Initial State
    function checkRoles() public {
        Assert.equal(escrow.buyer(), buyer, "Buyer role mismatch");
        Assert.equal(escrow.seller(), seller, "Seller role mismatch");
        Assert.equal(escrow.mediator(), mediator, "Mediator role mismatch");
    }

    // Test 2: Deposit Funds
    // Tag to send 100 Wei to this test function
    /// #value: 100
    function testDeposit() public payable {
        // Call deposit as buyer (msg.sender is this contract)
        escrow.deposit{value: 100 wei}();
        
        // Verify contract balance
        Assert.equal(address(escrow).balance, uint256(100), "Escrow balance incorrect");
    }

    // Test 3: Approve Release (As Buyer)
    function testApprove() public {
        // Buyer approves
        escrow.approveRelease();
        
        // Verify approvals count is 1
        Assert.equal(uint256(escrow.approvals()), uint256(1), "Approval count should be 1");
        
        // Verify status is still "Pending" (need 2 to release)
        string memory status = escrow.getEscrowStatus();
        Assert.equal(status, "Pending", "Status should be Pending");
    }
}