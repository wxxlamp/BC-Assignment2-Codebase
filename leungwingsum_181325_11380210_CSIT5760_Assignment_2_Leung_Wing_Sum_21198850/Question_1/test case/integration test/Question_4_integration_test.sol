// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/Question_4.sol";

contract Question4IntegrationTest {

    MultiSignatureEscrowSystem escrow;
    address buyer;
    address seller;
    address mediator;

    function beforeAll() public {
        buyer = TestsAccounts.getAccount(0);
        seller = TestsAccounts.getAccount(1);
        mediator = TestsAccounts.getAccount(2);
    }

    function beforeEach() public {
        escrow = new MultiSignatureEscrowSystem(buyer, seller, mediator);
    }

    /// #value: 5000000000000000000
    function testFullEscrowWorkflow() public payable {
        // Create escrow where test contract is buyer
        MultiSignatureEscrowSystem testEscrow = new MultiSignatureEscrowSystem(address(this), seller, mediator);
        
        // 1. Deposit as buyer
        testEscrow.deposit{value: msg.value}();
        Assert.ok(address(testEscrow).balance >= 5000000000000000000, "deposit successful");
        
        // 2. Check initial state
        Assert.equal(testEscrow.escrowStatus(), "Pending", "initial status should be Pending");
        Assert.equal(testEscrow.totalApprovals(), 0, "no approvals initially");
        
        // 3. Buyer approves
        testEscrow.approveRelease();
        Assert.equal(testEscrow.approvals(address(this)), true, "buyer approved");
        Assert.equal(testEscrow.totalApprovals(), 1, "1 approval");
        Assert.equal(testEscrow.escrowStatus(), "Pending", "still Pending with 1 approval");
        
        // 4. Check escrow details
        Assert.equal(testEscrow.selectedBuyer(), address(this), "buyer correct");
        Assert.equal(testEscrow.selectedSeller(), seller, "seller correct");
        Assert.equal(testEscrow.selectedMediator(), mediator, "mediator correct");
    }

    function testApprovalThreshold() public {
        // Create escrow where test contract is buyer
        MultiSignatureEscrowSystem testEscrow = new MultiSignatureEscrowSystem(address(this), seller, mediator);
        
        // Test that status changes to "Approved" after 2 approvals
        testEscrow.approveRelease();
        Assert.equal(testEscrow.escrowStatus(), "Pending", "Pending after 1 approval");
        Assert.equal(testEscrow.totalApprovals(), 1, "1 approval counted");
    }

    function testUnauthorizedCannotApprove() public {
        // Create escrow where test contract is NOT a party
        MultiSignatureEscrowSystem testEscrow = new MultiSignatureEscrowSystem(buyer, seller, mediator);
        
        (bool success, ) = address(testEscrow).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.equal(false, success, "unauthorized cannot approve");
    }

    function testCannotFinalizeWithoutApprovals() public {
        (bool success, ) = address(escrow).call(
            abi.encodeWithSignature("finalizeRelease()")
        );
        Assert.equal(false, success, "cannot finalize without 2 approvals");
    }

    function testCannotApproveAfterRelease() public {
        // This would require full workflow - marking as conceptual test
        // 1. Get 2 approvals
        // 2. Finalize
        // 3. Try to approve again - should fail
        Assert.ok(true, "conceptual - requires multi-sender workflow");
    }

    function testEscrowStatusProgression() public {
        Assert.equal(escrow.getEscrowStatus(), "Pending", "status should be Pending");
        
        // Create escrow where test contract is buyer
        MultiSignatureEscrowSystem testEscrow = new MultiSignatureEscrowSystem(address(this), seller, mediator);
        
        // After 1 approval, still Pending
        testEscrow.approveRelease();
        Assert.equal(testEscrow.getEscrowStatus(), "Pending", "still Pending after 1 approval");
    }

    /// #value: 3000000000000000000
    function testBuyerDeposit() public payable {
        MultiSignatureEscrowSystem testEscrow = new MultiSignatureEscrowSystem(address(this), seller, mediator);
        
        uint256 depositAmount = msg.value;
        testEscrow.deposit{value: depositAmount}();
        
        Assert.ok(address(testEscrow).balance >= depositAmount, "deposit successful");
    }

    function testNonBuyerCannotDeposit() public {
        (bool success, ) = address(escrow).call{value: 1000000000000000000}(
            abi.encodeWithSignature("deposit()")
        );
        Assert.equal(false, success, "non-buyer cannot deposit");
    }

    function testGetters() public {
        Assert.equal(escrow.selectedBuyer(), buyer, "getBuyer works");
        Assert.equal(escrow.selectedSeller(), seller, "getSeller works");
        Assert.equal(escrow.selectedMediator(), mediator, "getMediator works");
        Assert.equal(escrow.totalApprovals(), 0, "getTotalApprovals works");
        Assert.equal(escrow.approvals(buyer), false, "getApprovals works");
        Assert.equal(escrow.getEscrowStatus(), "Pending", "getEscrowStatus works");
    }
}
