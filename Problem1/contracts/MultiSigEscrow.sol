// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MultiSigEscrow
/// @notice Three-party escrow: buyer deposits, and funds are released to seller after any two parties approve
contract MultiSigEscrow {
    address public buyer;
    address public seller;
    address public mediator;

    uint256 public depositedAmount;
    bool public fundsReleased;

    mapping(address => bool) public approved; // whether each participant has approved
    uint8 public approvalCount;

    // reentrancy guard
    bool private locked;

    // Events
    event Deposited(address indexed from, uint256 amount);
    event Approved(address indexed by);
    event Released(address indexed to, uint256 amount);
    event Refund(address indexed to, uint256 amount);

    modifier onlyParty() {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "not party");
        _;
    }

    modifier nonReentrant() {
        require(!locked, "reentrant");
        locked = true;
        _;
        locked = false;
    }

    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "zero");
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    /// @notice Buyer deposits funds (locks the funds)
    function deposit() external payable {
        require(msg.sender == buyer, "only buyer");
        require(msg.value > 0, "no funds");
        require(depositedAmount == 0 && !fundsReleased, "already funded or released");

        depositedAmount = msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Any party can call to approve release (each party only once)
    function approveRelease() external onlyParty {
        require(!fundsReleased, "already released");
        require(!approved[msg.sender], "already approved");
        require(depositedAmount > 0, "no deposit");

        approved[msg.sender] = true;
        approvalCount += 1;
        emit Approved(msg.sender);
    }

    /// @notice Release funds to seller when at least two parties have approved
    function finalizeRelease() external nonReentrant onlyParty {
        require(!fundsReleased, "already released");
        require(depositedAmount > 0, "no deposit");
        require(approvalCount >= 2, "need >=2 approvals");

        fundsReleased = true;
        uint256 amount = depositedAmount;
        depositedAmount = 0;

        (bool ok, ) = payable(seller).call{value: amount}("");
        require(ok, "transfer failed");

        emit Released(seller, amount);
    }

    /// @notice Refund the buyer if necessary (e.g., mediator decides to refund)
    /// @dev In this example, only the mediator can trigger a refund (can be modified as needed)
    function refundBuyer() external nonReentrant {
        require(msg.sender == mediator, "only mediator");
        require(!fundsReleased, "already released");
        require(depositedAmount > 0, "no deposit");

        uint256 amount = depositedAmount;
        depositedAmount = 0;
        fundsReleased = true; // mark as finished to prevent repeated actions

        (bool ok, ) = payable(buyer).call{value: amount}("");
        require(ok, "refund failed");

        emit Refund(buyer, amount);
    }

    /// @notice Returns current escrow status as a string
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        }
        if (depositedAmount == 0) {
            return "Pending"; // not deposited yet or initialized but no deposit
        }
        if (approvalCount >= 2) {
            return "Approved";
        }
        return "Pending";
    }
}
