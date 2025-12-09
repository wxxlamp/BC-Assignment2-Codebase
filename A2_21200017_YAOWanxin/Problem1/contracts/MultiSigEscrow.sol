// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title MultiSigEscrow
 * @dev 3-party escrow system requiring 2/3 approvals for fund release
 */
contract MultiSigEscrow {
    // Participant addresses
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;
    
    // Escrow state
    uint256 public depositAmount;
    bool public fundsReleased;
    
    // Approval tracking
    mapping(address => bool) public approvals;
    uint256 public approvalCount;
    
    // Events
    event DepositReceived(address indexed buyer, uint256 amount);
    event ApprovalGiven(address indexed approver);
    event FundsReleased(address indexed seller, uint256 amount);
    event EscrowCancelled();
    
    // Modifiers
    modifier onlyParties() {
        require(
            msg.sender == buyer || 
            msg.sender == seller || 
            msg.sender == mediator,
            "Only buyer, seller, or mediator can perform this action"
        );
        _;
    }
    
    modifier onlyBuyer() {
        require(msg.sender == buyer, "Only buyer can perform this action");
        _;
    }
    
    modifier notReleased() {
        require(!fundsReleased, "Funds already released");
        _;
    }
    
    /**
     * @dev Initialize escrow with all parties
     * @param _buyer Buyer address
     * @param _seller Seller address
     * @param _mediator Mediator address
     */
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Invalid buyer address");
        require(_seller != address(0), "Invalid seller address");
        require(_mediator != address(0), "Invalid mediator address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "All parties must be unique");
        
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }
    
    /**
     * @dev Deposit funds into escrow (buyer only)
     */
    function deposit() external payable onlyBuyer notReleased {
        require(msg.value > 0, "Deposit amount must be greater than 0");
        require(depositAmount == 0, "Deposit already made");
        
        depositAmount = msg.value;
        
        emit DepositReceived(msg.sender, msg.value);
    }
    
    /**
     * @dev Approve fund release (any party, once each)
     */
    function approveRelease() external onlyParties notReleased {
        require(depositAmount > 0, "No funds deposited");
        require(!approvals[msg.sender], "Already approved");
        
        approvals[msg.sender] = true;
        approvalCount++;
        
        emit ApprovalGiven(msg.sender);
        
        // Auto-release if we have 2 approvals
        if (approvalCount >= 2) {
            _releaseFunds();
        }
    }
    
    /**
     * @dev Manually trigger fund release if conditions met
     */
    function finalizeRelease() external onlyParties notReleased {
        require(approvalCount >= 2, "Insufficient approvals");
        _releaseFunds();
    }
    
    /**
     * @dev Internal function to release funds to seller
     */
    function _releaseFunds() internal {
        // Effects
        fundsReleased = true;
        uint256 amount = depositAmount;
        
        // Reset deposit amount to prevent reentrancy
        depositAmount = 0;
        
        // Emit event before external call
        emit FundsReleased(seller, amount);
        
        // Interactions
        payable(seller).transfer(amount);
    }
    
    /**
     * @dev Get current escrow status
     * @return Status message
     */
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        } else if (approvalCount >= 2) {
            return "Approved";
        } else if (depositAmount > 0) {
            return "Pending";
        } else {
            return "Awaiting Deposit";
        }
    }
    
    /**
     * @dev Get approval status of all parties
     * @return Three booleans indicating buyer, seller, mediator approval status
     */
    function getApprovalStatus() external view returns (bool, bool, bool) {
        return (approvals[buyer], approvals[seller], approvals[mediator]);
    }
    
    /**
     * @dev Get contract balance
     * @return Current Ether balance
     */
    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    /**
     * @dev Prevent accidental Ether transfers
     */
    receive() external payable {
        revert("Use deposit() function to fund escrow");
    }
}