// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract MultiSigEscrow {
    // Participant roles
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;

    // Escrow amount
    uint256 public escrowAmount;

    // Approvals mapping
    mapping(address => bool) private approvals;

    // Approval count
    uint256 private approvalCount;

    // Funds released flag
    bool private fundsReleased;

    // Events
    event ApprovalLogged(address indexed approver);
    event FundsReleased(address indexed seller, uint256 amount);
    event Deposited(uint256 amount);

    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Invalid buyer address");
        require(_seller != address(0), "Invalid seller address");
        require(_mediator != address(0), "Invalid mediator address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "Roles must be unique");
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    // Buyer deposits Ether
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(escrowAmount == 0, "Deposit already made");
        require(msg.value > 0, "Deposit must be greater than 0");
        escrowAmount = msg.value;
        emit Deposited(msg.value);
    }

    // Approve release
    function approveRelease() external {
        require(
            msg.sender == buyer ||
            msg.sender == seller ||
            msg.sender == mediator,
            "Unauthorized"
        );
        require(!approvals[msg.sender], "Already approved");
        require(escrowAmount > 0, "No deposit made");
        require(!fundsReleased, "Funds already released");

        approvals[msg.sender] = true;
        approvalCount++;
        emit ApprovalLogged(msg.sender);
    }

    // Finalize release if >=2 approvals
    function finalizeRelease() external {
        require(approvalCount >= 2, "Need at least 2 approvals");
        require(!fundsReleased, "Funds already released");

    // Effects: Update state first
        fundsReleased = true;

    // Interactions: Transfer Ether
        payable(seller).transfer(escrowAmount);

    // Emit event last
        emit FundsReleased(seller, escrowAmount);
    }

    // Get escrow status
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