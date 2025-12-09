// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title Multi-Signature Escrow System
 * @dev A three-party escrow contract where funds are released when any two parties approve
 */
contract MultiSigEscrow {
    // Participant roles
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;
    
    // Escrow state variables
    uint256 public depositAmount;
    uint256 public approvalCount;
    bool public fundsReleased;
    
    // Track approvals from each party
    mapping(address => bool) public approvals;
    
    // Events
    event Deposited(address indexed buyer, uint256 amount);
    event Approved(address indexed approver);
    event Released(address indexed seller, uint256 amount);
    event DisputeResolved(address indexed resolver, bool releaseFunds);
    
    // Modifiers
    modifier onlyParties() {
        require(
            msg.sender == buyer || 
            msg.sender == seller || 
            msg.sender == mediator,
            "Only buyer, seller, or mediator can call this"
        );
        _;
    }
    
    modifier onlyBuyer() {
        require(msg.sender == buyer, "Only buyer can call this");
        _;
    }
    
    modifier notReleased() {
        require(!fundsReleased, "Funds already released");
        _;
    }
    
    modifier hasDeposit() {
        require(depositAmount > 0, "No funds deposited");
        _;
    }
    
    /**
     * @dev Constructor that initializes participant roles
     * @param _buyer Address of the buyer
     * @param _seller Address of the seller  
     * @param _mediator Address of the mediator
     */
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Invalid buyer address");
        require(_seller != address(0), "Invalid seller address");
        require(_mediator != address(0), "Invalid mediator address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, 
                "All parties must have unique addresses");
        
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }
    
    /**
     * @dev Allows buyer to deposit Ether into escrow
     */
    function deposit() external payable onlyBuyer notReleased {
        require(msg.value > 0, "Deposit amount must be greater than 0");
        require(depositAmount == 0, "Funds already deposited");
        
        depositAmount = msg.value;
        
        emit Deposited(msg.sender, msg.value);
    }
    
    /**
     * @dev Records approval from one of the three permitted parties
     * Each party can only approve once
     */
    function approveRelease() external onlyParties notReleased hasDeposit {
        require(!approvals[msg.sender], "Already approved");
        
        approvals[msg.sender] = true;
        approvalCount++;
        
        emit Approved(msg.sender);
        
        // Auto-finalize if we reach 2 approvals
        if (approvalCount >= 2) {
            _finalizeRelease();
        }
    }
    
    /**
     * @dev Transfers locked funds to seller once at least two unique approvals exist
     * Can be called manually or automatically via approveRelease
     */
    function finalizeRelease() external onlyParties notReleased hasDeposit {
        require(approvalCount >= 2, "Insufficient approvals");
        _finalizeRelease();
    }
    
    /**
     * @dev Internal function to handle fund release logic
     */
    function _finalizeRelease() internal {
        require(approvalCount >= 2, "Minimum 2 approvals required");
        require(!fundsReleased, "Funds already released");
        require(address(this).balance >= depositAmount, "Insufficient contract balance");
        
        fundsReleased = true;
        
        emit Released(seller, depositAmount);

        // Transfer funds to seller
        (bool success, ) = seller.call{value: depositAmount}("");
        require(success, "Transfer failed");
    }
    
    /**
     * @dev Returns current escrow status as a string
     * @return status Current state: "Pending", "Approved", or "Funds Released"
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
     * @dev Get contract balance
     * @return Current balance of the escrow contract
     */
    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}