// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MultiSignatureEscrow {
    address public buyer;
    address public seller;
    address public mediator;

    uint8 private approvals; 
    mapping(address => bool) public hasApproved; 
    uint256 public escrowBalance;

    enum EscrowStatus { Pending, Approved, Released }
    EscrowStatus private status;

    event Deposited(address indexed from, uint256 amount);
    event ApprovalReceived(address indexed approver, uint8 totalApprovals);
    event FundsReleased(address indexed to, uint256 amount);

    modifier onlyParticipants() {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "Not an escrow participant");
        _;
    }

    modifier notApproved() {
        require(!hasApproved[msg.sender], "Already approved");
        _;
    }

    constructor(address _buyer, address _seller, address _mediator) {
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        status = EscrowStatus.Pending;
    }

    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(msg.value > 0, "Deposit must be positive");
        require(status == EscrowStatus.Pending, "Escrow not pending");

        escrowBalance += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    receive() external payable {
        revert("Use deposit() to send funds");
    }

    function approveRelease() external onlyParticipants notApproved {
        require(status == EscrowStatus.Pending, "Escrow not pending");

        hasApproved[msg.sender] = true;
        approvals += 1;

        emit ApprovalReceived(msg.sender, approvals);
    }

    function finalizeRelease() external {
        require(status == EscrowStatus.Pending || status == EscrowStatus.Approved, "Funds already finalized and released");
        require(approvals >= 2, "Not enough approvals");
        require(escrowBalance > 0, "No funds to transfer");

        status = EscrowStatus.Approved;

        uint256 amount = escrowBalance;
        escrowBalance = 0;

        (bool sent, ) = payable(seller).call{value: amount}("");
        require(sent, "Failed to send funds");
        
        status = EscrowStatus.Released;

        emit FundsReleased(seller, amount);
    }

    function getEscrowStatus() external view returns (string memory) {
        if (status == EscrowStatus.Pending) return "Pending";
        if (status == EscrowStatus.Approved) return "Approved";
        if (status == EscrowStatus.Released) return "Funds Released";
        return "";
    }    
}
