// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract Escrow {
    address public buyer;
    address public seller;
    address public mediator;
    uint256 public escrowAmount;
    uint8 public approvals;
    bool public fundsReleased;
    mapping(address => bool) public hasApproved;

    event Deposited(address indexed buyer, uint256 amount);
    event ReleaseApproved(address indexed approver);
    event FundsReleased(address indexed seller, uint256 amount);

    modifier onlyParticipant() {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "Not a participant");
        _;
    }

    constructor(address _buyer, address _seller, address _mediator) {
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    function deposit() public payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(escrowAmount == 0, "Already deposited");
        escrowAmount = msg.value;
        emit Deposited(buyer, escrowAmount);
    }

    function approveRelease() public onlyParticipant {
        require(escrowAmount > 0, "No funds in escrow");
        require(!hasApproved[msg.sender], "Already approved");
        hasApproved[msg.sender] = true;
        approvals++;

        emit ReleaseApproved(msg.sender);

        if (approvals >= 2 && !fundsReleased) {
            finalizeRelease();
        }
    }

    function finalizeRelease() private {
        require(approvals >= 2, "Not enough approvals");
        fundsReleased = true;
        (bool success, ) = seller.call{value: escrowAmount}("");
        require(success, "Transfer failed");
        emit FundsReleased(seller, escrowAmount);
    }

    function getEscrowStatus() public view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        } else if (approvals >= 2) {
            return "Approved";
        } else {
            return "Pending";
        }
    }
}
