// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @author LAM Calvin, SID:21023706

contract MultiSigEscrow {

    address private immutable buyer;
    address private immutable seller;
    address private immutable mediator;

    // State of Escrow
    uint256 private depositAmount;        
    uint8 private approvals;              
    mapping(address => bool) private hasApproved; 
    bool private fundsReleased;
    bool private locked;

    modifier nonReentrant() {
    require(!locked, "Reentrant call");
    locked = true;
    _;
    locked = false;
}            

    enum Status { Pending, Approved, FundsReleased }// Escrow status 
    Status private escrowStatus;

    // Events
    event FundsDeposited(address indexed from, uint256 amount);
    event ApprovalReceived(address indexed from, uint8 totalApprovals);
    event FundsReleased(address indexed to, uint256 amount);

    // Set buyer, seller, mediator addresses at deployment
    constructor(address _buyer, address _seller, address _mediator) {
        //require 3 different address for each roles
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "Empty address is not allowed");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "Three different address for each role required");
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        escrowStatus = Status.Pending;
    }

    // Buyer funds the escrow contract
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit funds");
        require(depositAmount == 0, "Deposit already made"); //Prevent re-deposit 
        require(msg.value > 0, "Insufficient Balance");
        depositAmount = msg.value;
        escrowStatus = Status.Pending; //Immediately set to pending status if buyer already deposit funds
        emit FundsDeposited(msg.sender, msg.value);
    }

    // Approve Realease for each role
    function approveRelease() external {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "Not a participant"); //preventing non-participants from approving
        require(depositAmount > 0, "No funds in escrow yet");
        require(!fundsReleased, "Already finalized");
        require(!hasApproved[msg.sender], "Already approved"); //Prevent re-approved counts or actions
        hasApproved[msg.sender] = true;
        approvals++;
        emit ApprovalReceived(msg.sender, approvals);

        if (approvals >= 2) {
            escrowStatus = Status.Approved;
        }
    }

    //Transfer funds to seller if 2 or more parties have approved
    function finalizeRelease() external nonReentrant {
        require(depositAmount > 0, "No funds to release");
        require(approvals >= 2, "Not enough approvals");
        require(!fundsReleased, "Transfer Finalized ");

        fundsReleased = true;
        escrowStatus = Status.FundsReleased;

        (bool success, ) = seller.call{value: depositAmount}("");
        require(success, "Transfer failed");

        emit FundsReleased(seller, depositAmount);
    }

    //Get status string for checking real time Transfer Status
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        } else if (approvals >= 2) {
            return "Approved";
        } else {
            return "Pending";
        }
    }
}
