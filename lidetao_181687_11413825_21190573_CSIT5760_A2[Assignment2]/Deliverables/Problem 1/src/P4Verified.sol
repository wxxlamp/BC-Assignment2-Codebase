// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract MultiSigEscrowSystem {
    address public immutable BUYER;
    address public immutable SELLER;
    address public immutable MEDIATOR;
    uint256 public escrowFund;
    uint256 public approvalCount;
    bool public rewardReleased;
    mapping(address => bool) public approvals;

    error NotParticipant();
    error AlreadyDeposited();
    error AlreadyApproved();
    error InsufficientApprovals();
    error AlreadyReleased();
    error NoFundsToRelease();

    event RewardDeposited(address indexed buyer, uint256 amount);
    event TransactionApproved(address indexed approver);
    event RewardReleased(address indexed seller, uint256 amount);

    constructor(address _buyer, address _seller, address _mediator) {
        BUYER = _buyer;
        SELLER = _seller;
        MEDIATOR = _mediator;
    }

    function deposit() external payable {
        if (msg.sender != BUYER) revert NotParticipant();
        if (escrowFund != 0) revert AlreadyDeposited();
        escrowFund = msg.value;
        emit RewardDeposited(msg.sender, msg.value);
    }

    function approveRelease() external {
        if (msg.sender != BUYER && msg.sender != SELLER && msg.sender != MEDIATOR)
            revert NotParticipant();
        if (approvals[msg.sender]) revert AlreadyApproved();
        approvals[msg.sender] = true;
        approvalCount++;
        emit TransactionApproved(msg.sender);
    }

    function finalizeRelease() external {
        if (approvalCount < 2) revert InsufficientApprovals();
        if (rewardReleased) revert AlreadyReleased();
        if (escrowFund == 0) revert NoFundsToRelease();
        rewardReleased = true;
        payable(SELLER).transfer(escrowFund);
        emit RewardReleased(SELLER, escrowFund);
    }

    function getEscrowStatus() external view returns (string memory) {
        if (rewardReleased) return "Funds Released";
        if (approvalCount >= 2) return "Ready for Release";
        if (escrowFund > 0) return "Funds Deposited";
        return "Awaiting Deposit";
    }

    receive() external payable {}
}