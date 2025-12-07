// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/Address.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/**
 * @title MultiSigEscrow
 * @dev A three-party escrow system where funds are released when any two parties approve.
 *      Refund path is decoupled from release approvals: refund approvals are tracked separately.
 * @dev Designed for secure online commerce between unfamiliar parties.
 */
contract MultiSigEscrow is ReentrancyGuard {
    using Address for address payable;

    // Immutable participant addresses
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;

    // State variables
    uint256 public depositAmount;
    uint256 public depositTimestamp;
    bool public fundsReleased;

    // ---- Release approvals (keeps original public names for compatibility) ----
    mapping(address => bool) public approvals;   // release approvals (kept name)
    uint256 public approvalCount;                // release approval count (kept name)

    // ---- Refund approvals (new, decoupled from release approvals) ----
    mapping(address => bool) public refundApprovals;
    uint256 public refundApprovalCount;

    // Constants
    uint256 public constant REFUND_TIMEOUT = 30 days;
    uint256 public constant MAX_DEPOSIT    = 100 ether;

    // Events
    event DepositReceived(address indexed buyer, uint256 amount);
    event ApprovalGranted(address indexed approver);           // release approval
    event ApprovalRevoked(address indexed approver);           // release approval revoked
    event RefundApprovalGranted(address indexed approver);     // refund approval
    event RefundApprovalRevoked(address indexed approver);     // refund approval revoked
    event FundsReleased(address indexed seller, uint256 amount);
    event EscrowCompleted();
    event EmergencyRefund(address indexed buyer, uint256 amount);

    // Modifiers
    modifier onlyParties() {
        require(
            msg.sender == buyer ||
            msg.sender == seller ||
            msg.sender == mediator,
            "MultiSigEscrow: Not an authorized party"
        );
        _;
    }

    modifier onlyBuyer() {
        require(msg.sender == buyer, "MultiSigEscrow: Only buyer can call this");
        _;
    }

    modifier notReleased() {
        require(!fundsReleased, "MultiSigEscrow: Funds already released");
        _;
    }

    modifier hasDeposit() {
        require(depositAmount > 0, "MultiSigEscrow: No deposit made");
        _;
    }

    /**
     * @dev Initialize the escrow with three distinct parties
     */
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "MultiSigEscrow: Invalid buyer address");
        require(_seller != address(0), "MultiSigEscrow: Invalid seller address");
        require(_mediator != address(0), "MultiSigEscrow: Invalid mediator address");
        require(_buyer != _seller, "MultiSigEscrow: Buyer and seller must be different");
        require(_buyer != _mediator, "MultiSigEscrow: Buyer and mediator must be different");
        require(_seller != _mediator, "MultiSigEscrow: Seller and mediator must be different");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    /**
     * @dev Buyer deposits funds into escrow (only once).
     */
    function deposit() external payable onlyBuyer notReleased nonReentrant {
        require(msg.value > 0, "MultiSigEscrow: Deposit amount must be greater than 0");
        require(msg.value <= MAX_DEPOSIT, "MultiSigEscrow: Deposit exceeds maximum limit");
        require(depositAmount == 0, "MultiSigEscrow: Deposit already made");

        depositAmount   = msg.value;
        depositTimestamp = block.timestamp;

        emit DepositReceived(msg.sender, msg.value);
    }

    // ------------------------------------------------------------------------
    // Release approvals (two of three -> release to seller)
    // ------------------------------------------------------------------------

    /**
     * @dev Any party approves releasing funds to seller.
     *      Auto-releases when approvals reach 2.
     */
    function approveRelease() external onlyParties notReleased hasDeposit nonReentrant {
        require(!approvals[msg.sender], "MultiSigEscrow: Already approved release");

        approvals[msg.sender] = true;
        approvalCount += 1;
        emit ApprovalGranted(msg.sender);

        if (approvalCount >= 2) {
            _releaseFunds();
        }
    }

    /**
     * @dev Revoke release approval.
     */
    function revokeApproval() external onlyParties notReleased hasDeposit nonReentrant {
        require(approvals[msg.sender], "MultiSigEscrow: No release approval to revoke");

        approvals[msg.sender] = false;
        approvalCount -= 1;
        emit ApprovalRevoked(msg.sender);
    }

    // ------------------------------------------------------------------------
    // Refund approvals (decoupled from release approvals)
    // ------------------------------------------------------------------------

    /**
     * @dev Any party approves refunding funds to buyer.
     */
    function approveRefund() external onlyParties notReleased hasDeposit nonReentrant {
        require(!refundApprovals[msg.sender], "MultiSigEscrow: Already approved refund");

        refundApprovals[msg.sender] = true;
        refundApprovalCount += 1;
        emit RefundApprovalGranted(msg.sender);
    }

    /**
     * @dev Revoke refund approval.
     */
    function revokeRefundApproval() external onlyParties notReleased hasDeposit nonReentrant {
        require(refundApprovals[msg.sender], "MultiSigEscrow: No refund approval to revoke");

        refundApprovals[msg.sender] = false;
        refundApprovalCount -= 1;
        emit RefundApprovalRevoked(msg.sender);
    }

    // ------------------------------------------------------------------------
    // Emergency refund
    // ------------------------------------------------------------------------

    /**
     * @dev Emergency refund to buyer under either condition:
     * 1) Consensus: ALL THREE parties approved REFUND; or
     * 2) Timeout: 30 days passed AND at least ONE party approved REFUND.
     * (Refund approvals are separate from release approvals.)
     */
    function emergencyRefund() external onlyParties notReleased hasDeposit nonReentrant {
        // Condition 1: all three agree to refund
        bool allPartiesAgreeRefund =
            refundApprovals[buyer] &&
            refundApprovals[seller] &&
            refundApprovals[mediator];

        // Condition 2: timeout + at least one refund approval
        bool timeoutWithRefundApproval =
            (block.timestamp >= (depositTimestamp + REFUND_TIMEOUT)) &&
            (refundApprovalCount >= 1);

        require(
            allPartiesAgreeRefund || timeoutWithRefundApproval,
            "MultiSigEscrow: Cannot refund without consensus or timeout+refund approval"
        );

        fundsReleased = true;

        // CEI complete; now transfer
        payable(buyer).sendValue(depositAmount);
        emit EmergencyRefund(buyer, depositAmount);
        emit EscrowCompleted();
    }

    // ------------------------------------------------------------------------
    // Internal: release funds to seller
    // ------------------------------------------------------------------------
    function _releaseFunds() private {
        fundsReleased = true;

        // Use OpenZeppelin's sendValue for secure ETH transfer (call with return check)
        payable(seller).sendValue(depositAmount);

        emit FundsReleased(seller, depositAmount);
        emit EscrowCompleted();
    }

    // ------------------------------------------------------------------------
    // Receive / Fallback: block direct ETH sends and unknown calls
    // ------------------------------------------------------------------------
    receive() external payable {
        revert("MultiSigEscrow: Direct ETH transfers not allowed. Use deposit()");
    }

    fallback() external payable {
        revert("MultiSigEscrow: Function does not exist");
    }

    // ======================= VIEW FUNCTIONS =======================

    /**
     * @dev Get current escrow status: "Pending", "Approved", or "Funds Released".
     *      Note: "Approved" means release approvals >= 2 but not yet executed
     *      (normally会自动执行，保留此状态仅作显示逻辑).
     */
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        } else if (approvalCount >= 2) {
            return "Approved";
        } else {
            return "Pending";
        }
    }

    /**
     * @dev Release approval status (keeps original signature; uses release approvals).
     */
    function getApprovalStatus() external view returns (
        bool buyerApproved,
        bool sellerApproved,
        bool mediatorApproved,
        uint256 currentApprovals,
        bool canRelease
    ) {
        return (
            approvals[buyer],
            approvals[seller],
            approvals[mediator],
            approvalCount,
            approvalCount >= 2
        );
    }

    /**
     * @dev Refund approval status (new helper).
     */
    function getRefundApprovalStatus() external view returns (
        bool buyerApprovedRefund,
        bool sellerApprovedRefund,
        bool mediatorApprovedRefund,
        uint256 currentRefundApprovals,
        bool consensusForRefund
    ) {
        return (
            refundApprovals[buyer],
            refundApprovals[seller],
            refundApprovals[mediator],
            refundApprovalCount,
            refundApprovalCount == 3
        );
    }

    /**
     * @dev Check if emergency refund is currently available and why.
     */
    function checkRefundEligibility() external view returns (
        bool refundAvailable,
        string memory reason
    ) {
        if (fundsReleased) {
            return (false, "Funds already released");
        }
        if (depositAmount == 0) {
            return (false, "No deposit made");
        }

        // All three agree to refund
        if (refundApprovals[buyer] && refundApprovals[seller] && refundApprovals[mediator]) {
            return (true, "All parties agree to refund");
        }

        // Timeout condition
        if (block.timestamp >= (depositTimestamp + REFUND_TIMEOUT)) {
            if (refundApprovalCount >= 1) {
                return (true, "Timeout reached with at least one refund approval");
            } else {
                return (false, "Timeout reached but no refund approvals");
            }
        }

        return (false, "No refund conditions met");
    }

    /**
     * @dev Complete contract info
     */
    function getContractInfo() external view returns (
        address _buyer,
        address _seller,
        address _mediator,
        uint256 _depositAmount,
        uint256 _depositTimestamp,
        bool _fundsReleased,
        uint256 _releaseApprovalCount,
        uint256 contractBalance,
        uint256 timeUntilTimeout
    ) {
        uint256 timeoutTime     = depositTimestamp + REFUND_TIMEOUT;
        timeUntilTimeout        = block.timestamp < timeoutTime ? timeoutTime - block.timestamp : 0;

        return (
            buyer,
            seller,
            mediator,
            depositAmount,
            depositTimestamp,
            fundsReleased,
            approvalCount,              // release approvals
            address(this).balance,
            timeUntilTimeout
        );
    }

    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function getTimeUntilTimeout() external view returns (uint256) {
        if (depositTimestamp == 0) return 0;
        uint256 timeoutTime = depositTimestamp + REFUND_TIMEOUT;
        return block.timestamp < timeoutTime ? timeoutTime - block.timestamp : 0;
    }
}
