// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract ThreePartyEscrow {
    // State Variables
    address public immutable buyer;
    address public immutable seller;
    address public immutable arbiter;
    uint256 public immutable amount;
    uint256 public immutable fee;
    uint256 public immutable deadline;
    
    enum EscrowState { Active, Released, Cancelled, Disputed }
    EscrowState public state;

    // Events
    event EscrowCreated(address indexed buyer, address indexed seller, address indexed arbiter, uint256 amount);
    event FundsReleased(address indexed seller, uint256 amount);
    event EscrowCancelled();
    event DisputeResolved(address indexed winner, uint256 amount);
    event DisputeInitiated();

    // Modifiers
    modifier onlyParties() {
        require(
            msg.sender == buyer || 
            msg.sender == seller || 
            msg.sender == arbiter,
            "Unauthorized: Not a party to this escrow"
        );
        _;
    }
    
    modifier inState(EscrowState expectedState) {
        require(state == expectedState, "Invalid escrow state for this operation");
        _;
    }
    
    modifier beforeDeadline() {
        require(block.timestamp <= deadline, "Action cannot be performed after deadline");
        _;
    }

    // Constructor
    constructor(
        address _seller,
        address _arbiter,
        uint256 _fee
    ) payable {
        require(_seller != address(0), "Seller address cannot be zero");
        require(_arbiter != address(0), "Arbiter address cannot be zero");
        require(_fee < 100, "Arbiter fee cannot exceed 100%");
        require(msg.value > 0, "Escrow amount must be greater than zero");
        
        buyer = msg.sender;
        seller = _seller;
        arbiter = _arbiter;
        amount = msg.value;
        fee = _fee;
        deadline = block.timestamp + 30 days;
        state = EscrowState.Active;
        
        emit EscrowCreated(buyer, seller, arbiter, amount);
    }
    
    // Core Escrow Functions
    function releaseToSeller() external inState(EscrowState.Active) onlyParties {
        // Update state before any external interactions to prevent reentrancy
        state = EscrowState.Released;
        
        uint256 sellerAmount = (amount * (100 - fee)) / 100;
        uint256 arbiterAmount = amount - sellerAmount;
        
        emit FundsReleased(seller, sellerAmount);
        
        // Secure fund transfers using transfer() for gas limitation
        payable(seller).transfer(sellerAmount);
        
        if (arbiterAmount > 0) {
            payable(arbiter).transfer(arbiterAmount);
        }
    }
    
    function initiateDispute() external inState(EscrowState.Active) onlyParties beforeDeadline {
        state = EscrowState.Disputed;
        emit DisputeInitiated();
    }
    
    function resolveDispute(address winner, uint256 winnerAmount) external inState(EscrowState.Disputed) {
        require(msg.sender == arbiter, "Only arbiter can resolve disputes");
        require(winner == buyer || winner == seller, "Winner must be buyer or seller");
        require(winnerAmount <= amount, "Award amount cannot exceed escrow balance");
        
        // Update state before fund distribution
        state = EscrowState.Released;
        
        uint256 arbiterFee = (amount * fee) / 100;
        uint256 remainingAmount = amount - arbiterFee;
        
        emit DisputeResolved(winner, winnerAmount);
        
        if (winnerAmount > 0) {
            payable(winner).transfer(winnerAmount);
        }
        
        uint256 buyerRefund = remainingAmount - winnerAmount;
        if (buyerRefund > 0) {
            payable(buyer).transfer(buyerRefund);
        }
        
        if (arbiterFee > 0) {
            payable(arbiter).transfer(arbiterFee);
        }
    }
    
    function emergencyCancel() external inState(EscrowState.Active) onlyParties {
        require(block.timestamp > deadline, "Cannot cancel before deadline");
        
        // Update state before fund transfer
        state = EscrowState.Cancelled;
        
        emit EscrowCancelled();
        
        payable(buyer).transfer(amount);
    }
    
    // View Functions
    function getEscrowDetails() external view returns (
        address _buyer,
        address _seller,
        address _arbiter,
        uint256 _amount,
        uint256 _fee,
        uint256 _deadline,
        EscrowState _state
    ) {
        return (buyer, seller, arbiter, amount, fee, deadline, state);
    }
    
    function timeRemaining() external view returns (uint256) {
        return block.timestamp >= deadline ? 0 : deadline - block.timestamp;
    }
    
    function contractBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    function isParty(address _address) external view returns (bool) {
        return _address == buyer || _address == seller || _address == arbiter;
    }

    // Fallback Function
    receive() external payable {
        revert("Direct ETH transfers not allowed - use constructor");
    }
}