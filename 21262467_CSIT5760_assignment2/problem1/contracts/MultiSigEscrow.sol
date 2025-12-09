// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract MultiSigEscrow {
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;
    
    uint256 public escrowAmount;    // Escrowed funds (Wei)
    mapping(address => bool) public hasApproved; // Track approvals
    uint256 public approvalCount;   // Total approvals
    bool public fundsReleased;      // Release status
    
    event FundsDeposited(address indexed buyer, uint256 amount);
    event ReleaseApproved(address indexed approver, uint256 newApprovalCount);
    event FundsReleased(address indexed seller, uint256 amount);
    
    modifier onlyBuyer() {
        require(msg.sender == buyer, "Only buyer can deposit");
        _;
    }
    
    modifier onlyParticipant() {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Only participants can approve"
        );
        _;
    }
    
    modifier fundsNotReleased() {
        require(!fundsReleased, "Funds already released");
        _;
    }
    
    constructor(
        address _buyer,
        address _seller,
        address _mediator
    ) {
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "Zero address invalid");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "Duplicate addresses");
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }
    
    function deposit() external payable onlyBuyer fundsNotReleased {
        require(msg.value > 0, "Amount must be > 0");
        escrowAmount += msg.value;
        emit FundsDeposited(msg.sender, msg.value);
    }
    
    function approveRelease() external onlyParticipant fundsNotReleased {
        require(!hasApproved[msg.sender], "Already approved");
        hasApproved[msg.sender] = true;
        approvalCount++;
        emit ReleaseApproved(msg.sender, approvalCount);
    }
    
    /**
     * Fix: Adjust execution order: first modify state → then emit event → finally execute transfer
     * Reason: Ensure fundsReleased is set to true and escrowAmount is cleared (state modification completed) before executing external call, avoiding reentrancy duplicate fund release
     */
    function finalizeRelease() external fundsNotReleased {
        require(approvalCount >= 2, "Need at least 2 approvals");
        
        // Step 1: Save amount (avoid value change after subsequent state modification)
        uint256 amount = escrowAmount;
        // Step 2: Update state (first modify state: mark as released, clear amount)
        fundsReleased = true;
        escrowAmount = 0;
        // Step 3: Emit event (emit event first)
        emit FundsReleased(seller, amount);
        // Step 4: Execute external transfer (execute external call last)
        payable(seller).transfer(amount);
    }
    
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        } else if (approvalCount >= 2) {
            return "Approved";
        } else {
            return "Pending";
        }
    }
}