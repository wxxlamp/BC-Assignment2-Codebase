// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// 3-party multi-signature escrow: Buyer deposits funds, Seller receives after approval, Mediator resolves disputes
contract MultiSigEscrow {
    // Immutable addresses for 3 roles (cannot be changed post-deployment)
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;

    // Escrow status: PENDING (funds deposited, no approval), APPROVED (≥2 approvals), FUNDS_RELEASED (funds sent to seller)
    enum EscrowStatus { PENDING, APPROVED, FUNDS_RELEASED }

    // Core state variables
    bool public released;
    EscrowStatus private _status;
    uint256 private _depositAmount; // Escrowed funds amount (in Wei)
    mapping(address => bool) private _hasApproved; // Tracks who has approved release (prevents double-approval)
    uint256 private _approvalCount; // Total number of approvals (needs ≥2 to release)

    // Emitted when buyer deposits funds (for audit)
    event FundsDeposited(address indexed buyer, uint256 amount);
    // Emitted when a participant approves release (tracks approvers)
    event ReleaseApproved(address indexed approver);
    // Emitted when funds are successfully sent to seller
    event FundsReleased(address indexed seller, uint256 amount);

    // Restricts function access to only buyer, seller, or mediator
    modifier onlyParticipants() {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Unauthorized: Not a participant"
        );
        _;
    }

    // Restricts function access to only the buyer
    modifier onlyBuyer() {
        require(msg.sender == buyer, "Unauthorized: Not the buyer");
        _;
    }

    // Restricts function calls to only "PENDING" escrow status
    modifier onlyPending() {
        require(_status == EscrowStatus.PENDING, "Escrow is not in pending status");
        _;
    }

    /**
     * @param _buyer Address of the buyer (deposits funds)
     * @param _seller Address of the seller (receives funds after approval)
     * @param _mediator Address of the mediator (resolves disputes)
     * Initializes 3 roles (non-zero, distinct addresses) and sets status to PENDING
     */
    constructor(
        address _buyer,
        address _seller,
        address _mediator
    ) {
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "Addresses cannot be zero");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "Addresses must be distinct");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        _status = EscrowStatus.PENDING;
    }

    /**
     * Buyer deposits ETH into escrow (only 1 deposit allowed, amount > 0)
     */
    function deposit() external payable onlyBuyer {
        require(_depositAmount == 0, "Funds already deposited");
        require(msg.value > 0, "Deposit amount must be greater than zero");

        _depositAmount = msg.value;
        emit FundsDeposited(msg.sender, msg.value);
    }

    /**
     * Approve fund release (buyer/seller/mediator only, 1 approval per participant)
     * Auto-updates status to APPROVED when ≥2 approvals are received
     */
    function approveRelease() external onlyParticipants onlyPending {
        require(!_hasApproved[msg.sender], "You have already approved release");

        _hasApproved[msg.sender] = true;
        _approvalCount++;

        emit ReleaseApproved(msg.sender);

        if (_approvalCount >= 2) {
            _status = EscrowStatus.APPROVED;
        }
    }

    /**
     * Finalize fund release to seller (anyone can trigger if status is APPROVED)
     */
    function finalizeRelease() external {
        require(!released, "No funds to release"); // ← CHECK THIS FIRST!
        require(_status == EscrowStatus.APPROVED, "Escrow not approved for release");

        released = true;
        _status = EscrowStatus.FUNDS_RELEASED;
        uint256 amount = _depositAmount;

        (bool sent, ) = payable(seller).call{value: amount}("");
        require(sent, "Failed to send Ether");

        emit FundsReleased(seller, amount);
    }

    /**
     * Returns current escrow status as human-readable string ("Pending"/"Approved"/"Funds Released")
     */
    function getEscrowStatus() external view returns (string memory) {
        if (_status == EscrowStatus.PENDING) {
            return "Pending";
        } else if (_status == EscrowStatus.APPROVED) {
            return "Approved";
        } else {
            return "Funds Released";
        }
    }

    /**
     * @param participant Address of buyer/seller/mediator
     * Returns whether the participant has approved release (validates participant first)
     */
    function hasApproved(address participant) external view returns (bool) {
        require(
            participant == buyer || participant == seller || participant == mediator,
            "Not a valid participant"
        );
        return _hasApproved[participant];
    }

    /**
     * Returns total number of approvals received so far
     */
    function getApprovalCount() external view returns (uint256) {
        return _approvalCount;
    }

    /**
     * Fallback function: Accepts ETH only if sent by buyer and no funds are deposited (prevents lost funds)
     */
    receive() external payable {
        require(msg.sender == buyer && _depositAmount == 0, "Only buyer can deposit via deposit()");
        _depositAmount = msg.value;
        emit FundsDeposited(msg.sender, msg.value);
    }
}