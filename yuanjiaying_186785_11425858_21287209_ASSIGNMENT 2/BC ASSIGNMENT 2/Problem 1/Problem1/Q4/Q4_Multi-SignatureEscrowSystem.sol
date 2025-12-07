// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract ThreePartyEscrow {
    // Fixed participant addresses - immutable saves gas
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;
    
    // Escrow state tracking
    uint256 public escrowBalance;
    uint256 public approvalsReceived;
    bool public isCompleted;
    
    // Track which parties have approved the release
    mapping(address => bool) public hasGivenApproval;
    
    // Events for transparency and off-chain monitoring
    event DepositLocked(address indexed depositor, uint256 amount);
    event ApprovalRegistered(address indexed approver);
    event FundsReleased(address indexed recipient, uint256 amount);
    event EscrowCancelled();
    
    // Modifiers for access control and state checks
    modifier onlyParticipant() {
        require(
            msg.sender == buyer || 
            msg.sender == seller || 
            msg.sender == mediator,
            "Only buyer, seller, or mediator can perform this action"
        );
        _;
    }
    
    modifier whileActive() {
        require(!isCompleted, "Escrow already completed");
        _;
    }
    
    modifier hasFunds() {
        require(escrowBalance > 0, "No funds in escrow");
        _;
    }

    constructor(address _buyer, address _seller, address _mediator) {
        // Validate all addresses are valid and unique
        require(_buyer != address(0), "Buyer address cannot be zero");
        require(_seller != address(0), "Seller address cannot be zero");
        require(_mediator != address(0), "Mediator address cannot be zero");
        require(_buyer != _seller, "Buyer and seller must be different");
        require(_buyer != _mediator, "Buyer and mediator must be different");
        require(_seller != _mediator, "Seller and mediator must be different");
        
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }
    
    /**
     * Buyer deposits funds into escrow
     * Only buyer can call, must send ETH, prevents multiple deposits
     */
    function deposit() external payable {
        require(msg.sender == buyer, "Only the buyer can deposit funds");
        require(msg.value > 0, "Must deposit a positive amount of ETH");
        require(escrowBalance == 0, "Escrow already funded"); // Enhance security
        
        escrowBalance = msg.value;
        emit DepositLocked(msg.sender, msg.value);
    }
    
    /**
     * Any participant can approve fund release to seller
     * Prevents duplicate approvals, auto-releases if 2 approvals reached
     */
    function approveRelease() external onlyParticipant whileActive hasFunds {
        require(!hasGivenApproval[msg.sender], "This party has already approved");
        
        // Record the approval
        hasGivenApproval[msg.sender] = true;
        approvalsReceived++;
        
        emit ApprovalRegistered(msg.sender);
    }
    

    function finalizeRelease() external whileActive hasFunds {
        require(approvalsReceived >= 2, "Need at least 2 approvals to release funds");
        _releaseToSeller();
    }
    
    /**
     * Internal function to release funds to seller
     * Uses Checks-Effects-Interactions pattern to prevent reentrancy
     */
    function _releaseToSeller() internal {
        // Mark as completed first (Check-Effects-Interactions pattern)
        isCompleted = true;
        uint256 amountToSend = escrowBalance;
        escrowBalance = 0;
        
        // Send funds to seller
        (bool success, ) = seller.call{value: amountToSend}("");
        require(success, "Failed to send ETH to seller");
        
        emit FundsReleased(seller, amountToSend);
    }
    
    /**
     * Get current status of escrow for UI display
     * return Current status as human-readable string
     */
    function getEscrowStatus() external view returns (string memory) {
        if (isCompleted) {
            return "Funds Released";
        } else if (approvalsReceived >= 2) {
            return "Approved - Ready for Release";
        } else if (escrowBalance > 0) {
            return "Pending Approvals";
        } else {
            return "Pending Approvals";
        }
    }
    
    // Additional view functions for transparency
    
    /**
     * Check how many approvals have been received
     * return Number of approvals (0-3)
     */
    function getApprovalCount() external view returns (uint256) {
        return approvalsReceived;
    }
    
    /**
     * Check if a specific address has approved the release
     * param participant Address to check
     * return True if the address has approved
     */
    function checkApprovalStatus(address participant) external view returns (bool) {
        return hasGivenApproval[participant];
    }
    
    /**
     * Get current escrow balance
     * return Amount of ETH currently held in escrow
     */
    function getEscrowBalance() external view returns (uint256) {
        return escrowBalance;
    }
    
    /**
     * Emergency cancel function - only for demo purposes
     * In production, this would have time locks and multisig requirements
     */
    function emergencyCancel() external onlyParticipant whileActive {
        require(msg.sender == mediator, "Only mediator can cancel");
        require(approvalsReceived == 0, "Cannot cancel after approvals");
        
        isCompleted = true;
        uint256 refundAmount = escrowBalance;
        escrowBalance = 0;
        
        (bool success, ) = buyer.call{value: refundAmount}("");
        require(success, "Refund failed");
        
        emit EscrowCancelled();
    }
}