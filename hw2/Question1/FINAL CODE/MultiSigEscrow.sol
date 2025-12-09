// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MultiSigEscrow {
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;
    uint256 public escrowAmount; 
    uint256 public approvalCount; 
    mapping(address => bool) public hasApproved; 
    enum EscrowState { Pending, Approved, FundsReleased }
    EscrowState public currentState; 

    event FundsDeposited(address indexed buyer, uint256 amount);
    event ApprovalAdded(address indexed approver);
    event FundsReleased(address indexed seller, uint256 amount);

    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "Invalid address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "Roles must be distinct");
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        currentState = EscrowState.Pending;
    }

    modifier onlyBuyer() {
        require(msg.sender == buyer, "Only buyer can call");
        _;
    }

    modifier onlyParticipant() {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "Only participant can call");
        _;
    }

    modifier inState(EscrowState state) {
        require(currentState == state, "Invalid state");
        _;
    }

    function deposit() external payable onlyBuyer inState(EscrowState.Pending) {
        require(msg.value > 0, "Must deposit ETH");
        escrowAmount += msg.value;
        emit FundsDeposited(msg.sender, msg.value);
    }

    function approveRelease() external onlyParticipant inState(EscrowState.Pending) {
        require(!hasApproved[msg.sender], "Already approved");
        
        hasApproved[msg.sender] = true;
        approvalCount += 1;
        emit ApprovalAdded(msg.sender);

        if (approvalCount >= 2) {
            currentState = EscrowState.Approved;
        }
    }

    function finalizeRelease() external inState(EscrowState.Approved) {
        uint256 amount = escrowAmount;
        require(amount > 0, "No funds to release");

        (bool success, ) = seller.call{value: amount}("");
        require(success, "Release failed");
        
        escrowAmount = 0;
        currentState = EscrowState.FundsReleased;
        emit FundsReleased(seller, amount);
    }

    function getEscrowStatus() external view returns (string memory) {
        if (currentState == EscrowState.Pending) {
            return "Pending";
        } else if (currentState == EscrowState.Approved) {
            return "Approved";
        } else {
            return "Funds Released";
        }
    }

    receive() external payable {
        require(msg.sender == buyer && currentState == EscrowState.Pending, "Only buyer can deposit via this function");
        escrowAmount += msg.value;
        emit FundsDeposited(msg.sender, msg.value);
    }
}