// SPDX-License-Identifier: GPL-3.0
        
pragma solidity >=0.4.22 <0.9.0;

// This import is automatically injected by Remix
import "remix_tests.sol"; 

// This import is required to use custom transaction context
// Although it may fail compilation in 'Solidity Compiler' plugin
// But it will work fine in 'Solidity Unit Testing' plugin
import "remix_accounts.sol";
import "./HW1Q4.sol";

// File name must end with `_test.sol`
contract testSuite {
    HW1Q4 public escrowRelease; // used to test release-to-seller path
    HW1Q4 public escrowRefund;  // used to test refund-to-buyer path

    address buyer;
    address seller;
    address mediator;

    uint256 constant RELEASE_DEPOSIT = 1 ether;
    uint256 constant REFUND_DEPOSIT  = 2 ether;

    /// Runs once before all tests
    function beforeAll() public {
        // three parties from Remix test accounts
        buyer    = TestsAccounts.getAccount(0);
        seller   = TestsAccounts.getAccount(1);
        mediator = TestsAccounts.getAccount(2);

        // deploy two independent escrows
        escrowRelease = new HW1Q4(buyer, seller, mediator);
        escrowRefund  = new HW1Q4(buyer, seller, mediator);
    }

    // ------------------------------------------------------------------------
    // Scenario 1: deposit and 2-of-3 approvals -> release to seller
    // ------------------------------------------------------------------------

    /// Buyer deposits 1 ether into escrowRelease
    /// #sender: account-0
    /// #value: 1000000000000000000
    function testDepositReleaseEscrow() public payable {
        escrowRelease.deposit{value: msg.value}();

        Assert.equal(
            escrowRelease.depositAmount(),
            RELEASE_DEPOSIT,
            "Deposit amount for release escrow should be 1 ether"
        );
    }

    /// Buyer approves release (1st approval)
    /// #sender: account-0
    function testBuyerApprovesRelease() public {
        escrowRelease.approveRelease();

        (
            bool buyerApproved,
            bool sellerApproved,
            bool mediatorApproved,
            uint256 currentApprovals,
            bool canRelease
        ) = escrowRelease.getApprovalStatus();

        Assert.ok(buyerApproved, "Buyer should have approved release");
        Assert.equal(currentApprovals, uint(1), "Approval count should be 1 after buyer approval");
        Assert.equal(canRelease, false, "Should not be able to release with only one approval");
        Assert.equal(sellerApproved, false, "Seller should not have approved yet");
        Assert.equal(mediatorApproved, false, "Mediator should not have approved yet");
    }

    /// Seller approves release (2nd approval) -> funds are released to seller
    /// #sender: account-1
    function testSellerApprovesAndFundsReleased() public {
        uint256 sellerBalanceBefore = seller.balance;

        escrowRelease.approveRelease();

        bool released = escrowRelease.fundsReleased();
        Assert.ok(released, "Funds should be released after two approvals");

        Assert.equal(
            address(escrowRelease).balance,
            uint(0),
            "Escrow contract balance should be zero after release"
        );

        Assert.equal(
            seller.balance,
            sellerBalanceBefore + RELEASE_DEPOSIT,
            "Seller should receive the deposited 1 ether"
        );
    }

    // ------------------------------------------------------------------------
    // Scenario 2: full consensus refund (3-of-3 refund approvals)
    // ------------------------------------------------------------------------

    /// Buyer deposits 2 ether into escrowRefund
    /// #sender: account-0
    /// #value: 2000000000000000000
    function testDepositRefundEscrow() public payable {
        escrowRefund.deposit{value: msg.value}();

        Assert.equal(
            escrowRefund.depositAmount(),
            REFUND_DEPOSIT,
            "Deposit amount for refund escrow should be 2 ether"
        );
    }

    /// Buyer approves refund
    /// #sender: account-0
    function testBuyerApprovesRefund() public {
        escrowRefund.approveRefund();
        (
            bool buyerApprovedRefund,
            bool sellerApprovedRefund,
            bool mediatorApprovedRefund,
            uint256 currentRefundApprovals,
            bool consensusForRefund
        ) = escrowRefund.getRefundApprovalStatus();

        Assert.ok(buyerApprovedRefund, "Buyer should have approved refund");
        Assert.equal(currentRefundApprovals, uint(1), "Refund approvals should be 1");
        Assert.equal(consensusForRefund, false, "No full consensus yet");
        Assert.equal(sellerApprovedRefund, false, "Seller has not approved refund yet");
        Assert.equal(mediatorApprovedRefund, false, "Mediator has not approved refund yet");
    }

    /// Seller approves refund
    /// #sender: account-1
    function testSellerApprovesRefund() public {
        escrowRefund.approveRefund();
        (
            bool buyerApprovedRefund,
            bool sellerApprovedRefund,
            bool mediatorApprovedRefund,
            uint256 currentRefundApprovals,
            bool consensusForRefund
        ) = escrowRefund.getRefundApprovalStatus();

        Assert.ok(sellerApprovedRefund, "Seller should have approved refund");
        Assert.equal(currentRefundApprovals, uint(2), "Refund approvals should be 2");
        Assert.equal(consensusForRefund, false, "Still not full consensus");
        Assert.ok(buyerApprovedRefund, "Buyer approval should remain true");
        Assert.equal(mediatorApprovedRefund, false, "Mediator has not approved refund yet");
    }

    /// Mediator approves refund and then triggers emergencyRefund
    /// #sender: account-2
    function testMediatorApprovesRefundAndExecute() public {
        uint256 buyerBalanceBefore = buyer.balance;

        escrowRefund.approveRefund();
        escrowRefund.emergencyRefund();

        bool released = escrowRefund.fundsReleased();
        Assert.ok(released, "Funds should be marked as released after emergency refund");

        Assert.equal(
            address(escrowRefund).balance,
            uint(0),
            "Refund escrow balance should be zero after refund"
        );

        Assert.equal(
            buyer.balance,
            buyerBalanceBefore + REFUND_DEPOSIT,
            "Buyer should receive the refunded 2 ether"
        );
    }

    // ------------------------------------------------------------------------
    // Negative test: non-participant cannot call restricted functions
    // ------------------------------------------------------------------------

    /// #sender: account-9
    function testNonPartyCannotOperate() public {
        bool r;

        (r, ) = address(escrowRelease).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.ok(!r, "Non-party should not be able to approve release");

        (r, ) = address(escrowRefund).call(
            abi.encodeWithSignature("approveRefund()")
        );
        Assert.ok(!r, "Non-party should not be able to approve refund");

        (r, ) = address(escrowRefund).call(
            abi.encodeWithSignature("emergencyRefund()")
        );
        Assert.ok(!r, "Non-party should not be able to call emergencyRefund");
    }
}