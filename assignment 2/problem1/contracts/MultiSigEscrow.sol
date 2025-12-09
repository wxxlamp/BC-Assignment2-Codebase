// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MultiSigEscrow
 * @dev Escrow system requiring 2-of-3 approval to release funds
 * @notice Securely holds funds until buyer, seller, and mediator reach consensus
 */
contract MultiSigEscrow {
    // State variables
    address public buyer;
    address public seller;
    address public mediator;
    
    uint256 public escrowAmount;
    bool public fundsReleased;
    
    // Approval tracking
    mapping(address => bool) public hasApproved;
    uint256 public approvalCount;
    
    // Escrow status enum
    enum EscrowStatus {
        Pending,
        Deposited,
        Approved,
        Released
    }
    
    EscrowStatus public currentStatus;
    
    // Tracking events
    event FundsDeposited(
        address indexed depositor,
        uint256 amount,
        uint256 timestamp
    );
    
    event ApprovalGranted(
        address indexed approver,
        uint256 approvalCount,
        uint256 timestamp
    );
    
    event FundsReleased(
        address indexed recipient,
        uint256 amount,
        uint256 timestamp
    );
    
    /**
     * @dev Constructor initializes three parties
     * @param _buyer Buyer address
     * @param _seller Seller address
     * @param _mediator Mediator address
     */
    constructor(
        address _buyer,
        address _seller,
        address _mediator
    ) {
        require(_buyer != address(0), "Invalid buyer address");
        require(_seller != address(0), "Invalid seller address");
        require(_mediator != address(0), "Invalid mediator address");
        require(
            _buyer != _seller && 
            _buyer != _mediator && 
            _seller != _mediator,
            "All parties must have unique addresses"
        );
        
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        currentStatus = EscrowStatus.Pending;
    }
    
    /**
     * @dev Modifier: Only authorized parties can access
     */
    modifier onlyParties() {
        require(
            msg.sender == buyer || 
            msg.sender == seller || 
            msg.sender == mediator,
            "Unauthorized: Only parties can call"
        );
        _;
    }
    
    /**
     * @dev Modifier: Check if caller is buyer
     */
    modifier onlyBuyer() {
        require(msg.sender == buyer, "Unauthorized: Only buyer can deposit");
        _;
    }
    
    /**
     * @dev Allow buyer to deposit Ether into escrow
     */
    function deposit() external payable onlyBuyer {
        require(currentStatus == EscrowStatus.Pending, "Deposit already completed");
        require(msg.value > 0, "Deposit must be greater than zero");
        require(escrowAmount == 0, "Funds already deposited");
        
        escrowAmount = msg.value;
        currentStatus = EscrowStatus.Deposited;
        
        emit FundsDeposited(msg.sender, msg.value, block.timestamp);
    }
    
    /**
     * @dev Allow any of the three parties to approve fund release
     * @notice Each party can only approve once
     */
    function approveRelease() external onlyParties {
        require(currentStatus == EscrowStatus.Deposited || currentStatus == EscrowStatus.Approved, "Funds not yet deposited");
        require(!fundsReleased, "Funds already released");
        require(!hasApproved[msg.sender], "Already approved");
        
        hasApproved[msg.sender] = true;
        approvalCount++;
        
        emit ApprovalGranted(msg.sender, approvalCount, block.timestamp);
        
        // Update status if at least 2 approvals
        if (approvalCount >= 2) {
            currentStatus = EscrowStatus.Approved;
        }
    }
    
    /**
     * @dev Finalize and release funds to seller when 2+ approvals exist
     * @notice Any party can call once threshold is reached
     */
    function finalizeRelease() external onlyParties {
        require(currentStatus == EscrowStatus.Approved, "Insufficient approvals");
        require(!fundsReleased, "Funds already released");
        require(approvalCount >= 2, "At least 2 approvals required");
        require(escrowAmount > 0, "No funds to release");
        
        // Mark as released before transfer (reentrancy protection)
        fundsReleased = true;
        currentStatus = EscrowStatus.Released;
        
        uint256 amountToTransfer = escrowAmount;
        escrowAmount = 0;
        
        // Transfer funds to seller
        (bool success, ) = seller.call{value: amountToTransfer}("");
        require(success, "Transfer to seller failed");
        
        emit FundsReleased(seller, amountToTransfer, block.timestamp);
    }
    
    /**
     * @dev Return current escrow status as string
     * @return Status description: "Pending", "Deposited", "Approved", or "Funds Released"
     */
    function getEscrowStatus() external view returns (string memory) {
        if (currentStatus == EscrowStatus.Pending) {
            return "Pending";
        } else if (currentStatus == EscrowStatus.Deposited) {
            return "Deposited";
        } else if (currentStatus == EscrowStatus.Approved) {
            return "Approved";
        } else if (currentStatus == EscrowStatus.Released) {
            return "Funds Released";
        }
        return "Unknown";
    }
    
    /**
     * @dev Return detailed escrow information
     * @return _buyer Buyer address
     * @return _seller Seller address
     * @return _mediator Mediator address
     * @return _escrowAmount Amount held in escrow
     * @return _approvalCount Number of approvals received
     * @return _fundsReleased Whether funds have been released
     */
    function getEscrowDetails() external view returns (
        address _buyer,
        address _seller,
        address _mediator,
        uint256 _escrowAmount,
        uint256 _approvalCount,
        bool _fundsReleased
    ) {
        return (
            buyer,
            seller,
            mediator,
            escrowAmount,
            approvalCount,
            fundsReleased
        );
    }
    
    /**
     * @dev Check if specific party has approved
     * @param party Address to check
     * @return True if party has approved
     */
    function hasPartyApproved(address party) external view returns (bool) {
        require(
            party == buyer || party == seller || party == mediator,
            "Address is not a party to this escrow"
        );
        return hasApproved[party];
    }
    
    /**
     * @dev Return current balance of contract
     * @return Balance (Wei)
     */
    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    /**
     * @dev Emergency function: Refund to buyer if all parties agree
     * @notice Requires all 3 parties to approve for refund
     */
    function emergencyRefund() external onlyParties {
        require(!fundsReleased, "Funds already released");
        require(escrowAmount > 0, "No funds to refund");
        require(approvalCount == 3, "All three parties must approve for refund");
        require(
            hasApproved[buyer] && hasApproved[seller] && hasApproved[mediator],
            "All parties must approve"
        );
        
        fundsReleased = true;
        currentStatus = EscrowStatus.Released;
        
        uint256 amountToRefund = escrowAmount;
        escrowAmount = 0;
        
        (bool success, ) = buyer.call{value: amountToRefund}("");
        require(success, "Refund to buyer failed");
        
        emit FundsReleased(buyer, amountToRefund, block.timestamp);
    }
}
