// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
contract MultiSigEscrow {
    // Status Enums
    enum EscrowStatus {
        Pending,    // Funds deposited, pending approval
        Approved,   // ≥2 approvals received, pending release
        FundsReleased // Funds released to seller
    }
    // State Variables
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;
    uint256 public escrowAmount; // Escrowed funds (in Wei)
    EscrowStatus public currentStatus;
    // Approval status: address → has approved (prevents duplicate approvals)
    mapping(address => bool) private _hasApproved;
    uint256 public approvalCount; // Number of approvals
    // Events
    event DepositMade(address indexed buyer, uint256 amount, uint256 timestamp);
    event ReleaseApproved(address indexed approver, uint256 approvalCount, uint256 timestamp);
    event FundsReleased(address indexed seller, uint256 amount, uint256 timestamp);
    // Modifiers
    /**
     * @dev Ensures the caller is one of the three parties
     */
    modifier onlyParticipant() {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Escrow: Unauthorized participant"
        );
        _;
    }
    /**
     * @dev Ensures escrow status is Pending
     */
    modifier isPending() {
        require(currentStatus == EscrowStatus.Pending, "Escrow: Not in Pending status");
        _;
    }
    /**
     * @dev Ensures escrow status is Approved
     */
    modifier isApproved() {
        require(currentStatus == EscrowStatus.Approved, "Escrow: Not in Approved status");
        _;
    }
    // Constructor
    /**
     * @dev Initializes the three parties
     * @param _buyer Address of the buyer
     * @param _seller Address of the seller
     * @param _mediator Address of the mediator
     */
    constructor(
        address _buyer,
        address _seller,
        address _mediator
    ) {
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "Escrow: Zero address invalid");
        require(
            _buyer != _seller && _seller != _mediator && _buyer != _mediator,
            "Escrow: Participants must be distinct"
        );
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        currentStatus = EscrowStatus.Pending;
    }
    // Core Functions
    /**
     * @dev Buyer deposits funds into escrow
     */
    function deposit() external payable onlyParticipant {
        require(msg.sender == buyer, "Escrow: Only buyer can deposit");
        require(escrowAmount == 0, "Escrow: Deposit already made");
        require(msg.value > 0, "Escrow: Deposit amount must be positive");
        escrowAmount = msg.value;
        emit DepositMade(buyer, msg.value, block.timestamp);
    }
    /**
     * @dev One of the three parties approves fund release
     */
    function approveRelease() external onlyParticipant isPending {
        require(!_hasApproved[msg.sender], "Escrow: Already approved");
        _hasApproved[msg.sender] = true;
        unchecked {
            approvalCount++;
        }
        // Update status to Approved if ≥2 approvals
        if (approvalCount >= 2) {
            currentStatus = EscrowStatus.Approved;
        }
        emit ReleaseApproved(msg.sender, approvalCount, block.timestamp);
    }
    /**
     * @dev Releases funds to seller (restricted to participants)
     */
    function finalizeRelease() external isApproved onlyParticipant { // Add onlyParticipant modifier (fix V3)
        require(escrowAmount > 0, "Escrow: No funds to release");
        uint256 amount = escrowAmount;
        escrowAmount = 0;
        currentStatus = EscrowStatus.FundsReleased;
        // Transfer to seller
        (bool transferSuccess, ) = seller.call{value: amount}("");
        require(transferSuccess, "Escrow: Release transfer failed");
        emit FundsReleased(seller, amount, block.timestamp);
    }
    // Query Functions
    /**
     * @dev Gets current escrow status
     * @return Status string: "Pending", "Approved", "Funds Released"
     */
    function getEscrowStatus() external view returns (string memory) {
        if (currentStatus == EscrowStatus.Pending) {
            return "Pending";
        } else if (currentStatus == EscrowStatus.Approved) {
            return "Approved";
        } else {
            return "Funds Released";
        }
    }
    /**
     * @dev Checks if an address has approved
     * @param participant Address of the participant
     * @return Whether approved
     */
    function hasApproved(address participant) external view returns (bool) {
        return _hasApproved[participant];
    }
    // Security Protections
    /**
     * @dev Prevents accidental ETH transfers
     */
    receive() external payable {
        revert("Escrow: Direct ETH transfer not allowed. Use deposit()");
    }
}