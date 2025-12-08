// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract MultiSigEscrow is ReentrancyGuard {
    enum EscrowState {
        Pending,
        Approved,
        FundsReleased
    }

    address public immutable BUYER;
    address public immutable SELLER;
    address public immutable MEDIATOR;

    uint256 public depositAmount;
    EscrowState public currentState;

    mapping(address => bool) public hasApproved;
    uint256 public approvalCount;

    event ApprovalReceived(address indexed approver, uint256 timestamp);
    event FundsReleased(address indexed seller, uint256 amount, uint256 timestamp);
    event DepositReceived(address indexed buyer, uint256 amount, uint256 timestamp);

    modifier onlyBuyer() {
        _onlyBuyer();
        _;
    }

    function _onlyBuyer() internal view {
        require(msg.sender == BUYER, "Only buyer can call this function");
    }

    modifier onlyParticipants() {
        _onlyParticipants();
        _;
    }

    function _onlyParticipants() internal view {
        require(
            msg.sender == BUYER || msg.sender == SELLER || msg.sender == MEDIATOR,
            "Only buyer, seller, or mediator can call this function"
        );
    }

    modifier inState(EscrowState _state) {
        _inState(_state);
        _;
    }

    function _inState(EscrowState _state) internal view {
        require(currentState == _state, "Invalid state for this operation");
    }

    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Buyer cannot be zero address");
        require(_seller != address(0), "Seller cannot be zero address");
        require(_mediator != address(0), "Mediator cannot be zero address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "All parties must be unique");

        BUYER = _buyer;
        SELLER = _seller;
        MEDIATOR = _mediator;
        currentState = EscrowState.Pending;
        approvalCount = 0;
    }

    function deposit() external payable onlyBuyer inState(EscrowState.Pending) {
        require(msg.value > 0, "Deposit amount must be greater than zero");
        require(depositAmount == 0, "Deposit already made");

        depositAmount = msg.value;
        emit DepositReceived(BUYER, msg.value, block.timestamp);
    }

    function approveRelease() external onlyParticipants inState(EscrowState.Pending) {
        require(!hasApproved[msg.sender], "You have already approved");
        require(depositAmount > 0, "No deposit made yet");

        hasApproved[msg.sender] = true;
        approvalCount++;

        emit ApprovalReceived(msg.sender, block.timestamp);

        if (approvalCount >= 2) {
            currentState = EscrowState.Approved;
            finalizeRelease();
        }
    }

    function finalizeRelease() internal nonReentrant {
        require(approvalCount >= 2, "At least 2 approvals required for release");
        require(currentState == EscrowState.Approved, "Contract not approved for release");
        require(depositAmount > 0, "No funds to release");

        currentState = EscrowState.FundsReleased;

        emit FundsReleased(SELLER, depositAmount, block.timestamp);

        (bool success,) = payable(SELLER).call{value: depositAmount}("");
        require(success, "Funds transfer to seller failed");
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
}
