// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MultiSigEscrow
 * @dev Three-party escrow system for secure online commerce.
 *      Buyer deposits funds, seller receives funds after delivery, mediator resolves disputes.
 *      Funds are released only when any two parties (out of three) approve the release.
 */
contract MultiSigEscrow {
    enum State { Pending, Approved, FundsReleased }

    address public buyer;
    address public seller;
    address public mediator;

    State public state;
    uint256 public depositedAmount;

    mapping(address => bool) public hasApproved;
    uint256 public approvalsCount;

    event Deposited(address indexed from, uint256 amount);
    event Approval(address indexed by);
    event FundsReleased(address indexed to, uint256 amount);

    modifier onlyParticipants() {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "not participant");
        _;
    }

    /**
     * @dev Initializes the escrow with three participant addresses
     * @param _buyer Address of the buyer
     * @param _seller Address of the seller
     * @param _mediator Address of the mediator
     */
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Invalid buyer address");
        require(_seller != address(0), "Invalid seller address");
        require(_mediator != address(0), "Invalid mediator address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "Addresses must be unique");
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        state = State.Pending;
    }

    /**
     * @dev Allows buyer to deposit funds via receive function
     * @notice Only buyer can deposit funds
     */
    receive() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(msg.value > 0, "Deposit amount must be greater than zero");
        depositedAmount += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    /**
     * @dev Allows buyer to deposit funds via explicit deposit function
     * @notice Only buyer can deposit funds
     */
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(msg.value > 0, "Deposit amount must be greater than zero");
        depositedAmount += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    /**
     * @dev Records approval from one of the three parties
     * @notice Each party can only approve once
     * @notice If >=2 approvals are received, funds are automatically released to seller
     */
    function approveRelease() external onlyParticipants {
        require(state == State.Pending, "Escrow not in pending state");
        require(!hasApproved[msg.sender], "Already approved");
        hasApproved[msg.sender] = true;
        approvalsCount++;

        emit Approval(msg.sender);

        // Auto-release when 2 or more approvals are received
        if (approvalsCount >= 2) {
            state = State.Approved;
            finalizeRelease();
        }
    }

    /**
     * @dev Internal function to finalize and release funds to seller
     * @notice Called automatically when >=2 approvals are received
     * @notice Can also be called manually if needed (though current implementation is internal)
     */
    function finalizeRelease() internal {
        require(state == State.Approved, "Escrow not approved");
        require(depositedAmount > 0, "No funds to release");
        uint256 amount = depositedAmount;
        depositedAmount = 0;
        state = State.FundsReleased;
        payable(seller).transfer(amount);
        emit FundsReleased(seller, amount);
    }

    /**
     * @dev Returns the current escrow status as a string
     * @return "Pending", "Approved", or "Funds Released"
     */
    function getEscrowStatus() external view returns (string memory) {
        if (state == State.Pending) return "Pending";
        if (state == State.Approved) return "Approved";
        return "Funds Released";
    }
}

