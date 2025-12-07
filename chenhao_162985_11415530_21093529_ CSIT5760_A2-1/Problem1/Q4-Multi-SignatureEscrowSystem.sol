// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Multi-Signature Escrow Contract
contract MultiSigEscrow {
    address immutable public buyer;
    address immutable public seller;
    address immutable public mediator;

    uint256 public depositAmount;
    uint8 public approvalCount;
    bool public hasDeposited;

    // Escrow lifecycle states
    enum EscrowStatus { Pending, Approved, Released }
    EscrowStatus public status;

    // Track whether each participant has approved
    mapping(address => bool) public hasApproved;

    // Events for transparency and auditing
    event Deposited(address indexed buyer, uint256 amount);
    event Approved(address indexed approver, uint8 approvals);
    event Released(address indexed seller, uint256 amount);

    modifier onlyParticipant() {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Not authorized"
        );
        _;
    }

    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Buyer cannot be zero address");
        require(_seller != address(0), "Seller cannot be zero address");
        require(_mediator != address(0), "Mediator cannot be zero address");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        status = EscrowStatus.Pending;
    }

    /// @notice Buyer deposits Ether into escrow
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(depositAmount == 0, "Already deposited");
        require(!hasDeposited, "Buyer already deposited");
        require(msg.value > 0, "Must deposit > 0");

        depositAmount = msg.value;
        hasDeposited = true;
        
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Buyer, seller, or mediator can approve release (once each)
    function approveRelease() external onlyParticipant {
        require(status == EscrowStatus.Pending, "Escrow not pending");
        require(!hasApproved[msg.sender], "Already approved");

        hasApproved[msg.sender] = true;
        approvalCount++;

        emit Approved(msg.sender, approvalCount);

        // If at least two approvals, mark as Approved
        if (approvalCount >= 2) {
            status = EscrowStatus.Approved;
        }
    }

    /// @notice Releases funds to seller if at least 2 approvals are received
    function finalizeRelease() external onlyParticipant { // Fix: onlyParticipant 
        require(status == EscrowStatus.Approved, "Not enough approvals");
        require(depositAmount > 0, "No funds");

        uint256 amount = depositAmount;
        depositAmount = 0;
        status = EscrowStatus.Released;
        emit Released(seller, amount);

        payable(seller).transfer(amount);
    }

    /// @notice Returns the current escrow status as a string
    function getEscrowStatus() external view returns (string memory currentStatus) {
        if (status == EscrowStatus.Pending) return "Pending";
        if (status == EscrowStatus.Approved) return "Approved";
        return "Funds Released";
    }
}
