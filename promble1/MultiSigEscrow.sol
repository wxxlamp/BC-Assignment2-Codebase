// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MultiSigEscrow {
    // Participant addresses
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;
    
    // Escrow state tracking
    uint256 public depositAmount;
    bool public buyerApproved;
    bool public sellerApproved;
    bool public mediatorApproved;
    bool public fundsReleased;
    
    // Events for tracking and auditing
    event DepositReceived(address indexed from, uint256 amount);
    event ApprovalGiven(address indexed by);
    event FundsReleased(address indexed to, uint256 amount);
    
    // Modifier to ensure only participants can call certain functions
    modifier onlyParticipants() {
        require(
            msg.sender == buyer || 
            msg.sender == seller || 
            msg.sender == mediator,
            "Only participants can call this function"
        );
        _;
    }
    
    // Modifier to prevent actions after funds are released
    modifier beforeRelease() {
        require(!fundsReleased, "Funds already released");
        _;
    }
    
    // Constructor: initialize participant roles
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Invalid buyer address");
        require(_seller != address(0), "Invalid seller address");
        require(_mediator != address(0), "Invalid mediator address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, 
                "Participants must have unique addresses");
        
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }
    
    // Deposit function: buyer sends Ether to lock funds
    function deposit() external payable beforeRelease {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(msg.value > 0, "Deposit amount must be greater than zero");
        require(depositAmount == 0, "Deposit already made");
        
        depositAmount = msg.value;
        emit DepositReceived(msg.sender, msg.value);
    }
    
    // Approval function: any participant can approve release
    function approveRelease() external onlyParticipants beforeRelease {
        require(depositAmount > 0, "No funds in escrow");
        
        if (msg.sender == buyer && !buyerApproved) {
            buyerApproved = true;
        } else if (msg.sender == seller && !sellerApproved) {
            sellerApproved = true;
        } else if (msg.sender == mediator && !mediatorApproved) {
            mediatorApproved = true;
        } else {
            revert("Already approved by this participant");
        }
        
        emit ApprovalGiven(msg.sender);
        
        // Auto-finalize if we have at least 2 approvals
        if (getApprovalCount() >= 2) {
            finalizeRelease();
        }
    }
    
    // Finalize release: transfer funds to seller if consensus reached
    function finalizeRelease() public beforeRelease {
        require(depositAmount > 0, "No funds in escrow");
        require(getApprovalCount() >= 2, "Insufficient approvals");
        
        fundsReleased = true;
        payable(seller).transfer(depositAmount);
        
        emit FundsReleased(seller, depositAmount);
    }
    
    // Get current approval count
    function getApprovalCount() public view returns (uint256) {
        uint256 count = 0;
        if (buyerApproved) count++;
        if (sellerApproved) count++;
        if (mediatorApproved) count++;
        return count;
    }
    
    // Get current escrow status as a string
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        } else if (getApprovalCount() >= 2) {
            return "Approved";
        } else if (depositAmount > 0) {
            return "Pending";
        } else {
            return "Not Funded";
        }
    }
    
    // Prevent accidental Ether transfers
    receive() external payable {
        revert("Use deposit() function to fund escrow");
    }
    
    fallback() external payable {
        revert("Invalid function call");
    }
}