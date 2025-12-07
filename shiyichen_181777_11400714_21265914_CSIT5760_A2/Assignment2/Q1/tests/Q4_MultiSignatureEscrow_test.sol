// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../Q4_MultiSignatureEscrow.sol";

/// @title Remix unit + integration tests for MultiSignatureEscrow
/// Uses inheritance + #sender to simulate buyer / seller / mediator roles
contract MultiSignatureEscrowTest is MultiSignatureEscrow {
    address public buyerAddr;
    address public sellerAddr;
    address public mediatorAddr;
    address public outsiderAddr;

    constructor()
        MultiSignatureEscrow(
            // buyer
            TestsAccounts.getAccount(1),
            // seller
            TestsAccounts.getAccount(2),
            // mediator
            TestsAccounts.getAccount(3)
        )
    {
        buyerAddr    = TestsAccounts.getAccount(1);
        sellerAddr   = TestsAccounts.getAccount(2);
        mediatorAddr = TestsAccounts.getAccount(3);
        outsiderAddr = TestsAccounts.getAccount(4);
    }

    /// --------- Basic constructor + initial state checks ---------
    function beforeAll() public {
        // Check if constructor correctly set the roles
        Assert.equal(buyer,    buyerAddr,    "Buyer incorrect");
        Assert.equal(seller,   sellerAddr,   "Seller incorrect");
        Assert.equal(mediator, mediatorAddr, "Mediator incorrect");

        Assert.equal(depositWei, uint256(0), "Initial depositWei should be 0");
        Assert.ok(!released, "Initial released should be false");
        Assert.equal(approvalCounts, uint256(0), "Initial approvals should be 0");

        string memory status = this.getEscrowStatus();
        Assert.equal(status, "Pending", "Initial status should be Pending");
    }

    /// --------- deposit tests ---------

    /// buyer (account-1) deposits normally, msg.value > 0
    /// Use #value to attach ETH to this transaction
    /// #sender: account-1
    /// #value: 1000
    function testBuyerDepositSuccess() public payable{
        uint256 before = depositWei;

        // Directly call deposit(). Since this contract inherits the contract under test,
        // this is an internal call, and msg.sender remains account-1 (specified by #sender)
        deposit();

        Assert.equal(
            depositWei,
            before + 1000,
            "depositWei should increase by 1000"
        );
    }

    /// Non-buyer calling deposit should trigger the "Only buyer can deposit" require
    /// We do not care about the exact error string, only that it reverts; use low-level call to capture it
    function testNonBuyerDepositReverts() public {
        // Here msg.sender is this test contract address (not buyerAddr)
        // Use address(this).call to externally call deposit()
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("deposit()")
        );
        Assert.ok(!ok, "Non-buyer calling deposit should revert");
    }

    /// --------- approveRelease tests ---------

    /// buyer (account-1) approves for the first time; should succeed and count becomes 1
    /// #sender: account-1
    function testBuyerApproveFirstTime() public {
        // Reset related state to avoid interference from other tests
        released = false;
        approvalCounts = 0;
        approved[buyerAddr] = false;

        approveRelease();

        Assert.ok(approved[buyerAddr], "Buyer should be marked as approved");
        Assert.equal(approvalCounts, uint256(1), "Approval count should be 1");
    }

    /// buyer approves again; should revert ("Already approved")
    /// #sender: account-1
    function testBuyerApproveSecondTimeReverts() public {
        // First ensure there has already been one approval
        released = false;
        approvalCounts = 0;
        approved[buyerAddr] = false;
        approveRelease();

        // Second approval uses low-level call to capture revert
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.ok(!ok, "Second approve by same buyer should revert");
    }

    /// When released = true, calling approveRelease should revert ("Already released")
    /// #sender: account-1
    function testApproveWhenReleasedReverts() public {
        released = true;
        approvalCounts = 0;
        approved[buyerAddr] = false;

        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.ok(!ok, "approveRelease after released should revert");
    }

    /// approveRelease called by a non-party should trigger onlyParty require
    /// Here we do not use #sender, but directly call via address(this),
    /// because buyer/seller/mediator are account-1/2/3, and this contract address is none of them.
    function testApproveReleaseNonPartyReverts() public {
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.ok(!ok, "approveRelease by non-party should revert");
    }

    /// --------- finalizeRelease tests (error branches) ---------

    /// When there is no depositWei, finalizeRelease should revert ("No deposit locked")
    function testFinalizeNoDepositReverts() public {
        released = false;
        depositWei = 0;
        approvalCounts = 2; // Even if approvals are enough, there must still be a deposit

        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("finalizeRelease()")
        );
        Assert.ok(!ok, "finalizeRelease with no deposit should revert");
    }

    /// depositWei > 0 but approvalCounts < 2 should revert ("Need >= 2 approvals")
    function testFinalizeNotEnoughApprovalsReverts() public {
        released = false;
        depositWei = 100;
        approvalCounts = 1;

        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("finalizeRelease()")
        );
        Assert.ok(!ok, "finalizeRelease with <2 approvals should revert");
    }

    /// When released is already true, calling finalizeRelease again should revert ("Already released")
    function testFinalizeAlreadyReleasedReverts() public {
        released = true;
        depositWei = 100;
        approvalCounts = 2;

        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("finalizeRelease()")
        );
        Assert.ok(!ok, "finalizeRelease when released should revert");
    }

    /// --------- getEscrowStatus state transition tests ---------

    function testGetEscrowStatusTransitions() public {
        // Pending: released = false, approvalCounts < 2
        released = false;
        approvalCounts = 0;
        string memory status = this.getEscrowStatus();
        Assert.equal(status, "Pending", "Status should be Pending");

        // Approved: released = false, approvalCounts >= 2
        released = false;
        approvalCounts = 2;
        status = this.getEscrowStatus();
        Assert.equal(status, "Approved", "Status should be Approved");

        // Funds Released: released = true
        released = true;
        status = this.getEscrowStatus();
        Assert.equal(status, "Funds Released", "Status should be Funds Released");
    }

    /// --------- Integration test: full escrow -> release flow ---------
    ///
    /// buyer deposits + simulate >=2 approvals + finalizeRelease
    /// Check:
    /// - depositWei becomes zero
    /// - released is true
    /// - seller receives the corresponding amount
    /// - getEscrowStatus returns Funds Released
    ///
    /// #sender: account-1
    /// #value: 2000
    function testFullEscrowFlow() public payable{
        // Clean up state first
        released = false;
        approvalCounts = 0;
        depositWei = 0;

        // 1) buyer deposits (account-1), msg.value = 2000
        deposit();
        Assert.equal(depositWei, uint256(2000), "depositWei should be 2000 after deposit");

        // 2) Simulate two parties having approved
        //    For simplicity, directly set approvalCounts = 2,
        //    since approveRelease logic has already been tested above.
        approvalCounts = 2;

        // 3) finalizeRelease; check seller balance change
        uint256 sellerBefore = sellerAddr.balance;

        this.finalizeRelease();

        Assert.ok(released, "released should be true after finalize");
        Assert.equal(depositWei, uint256(0), "depositWei should be 0 after finalize");

        uint256 sellerAfter = sellerAddr.balance;
        Assert.equal(
            sellerAfter,
            sellerBefore + 2000,
            "Seller should receive the full deposit amount"
        );

        string memory status = this.getEscrowStatus();
        Assert.equal(status, "Funds Released", "Final status should be Funds Released");
    }
}
