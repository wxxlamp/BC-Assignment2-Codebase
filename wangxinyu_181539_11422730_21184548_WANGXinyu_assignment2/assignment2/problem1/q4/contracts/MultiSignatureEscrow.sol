// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MultiSignatureEscrow
 * @dev A 2-of-3 multi-signature escrow contract for secure buyer-seller transactions.
 *      - Buyer deposits funds.
 *      - Seller receives funds only after ≥2 approvals from {buyer, seller, mediator}.
 *      - Prevents double approvals, reentrancy, and duplicate payouts.
 */
contract MultiSignatureEscrow {
    // ==================
    // Events
    // ==================

    event Deposit(address indexed buyer, uint256 amount);
    event Approval(address indexed approver, uint256 totalApprovals);
    event FundsReleased(address indexed seller, uint256 amount);
    event EscrowStatusQueried(string status);

    // ==================
    // State Variables
    // ==================

    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;

    uint256 public depositAmount;          // Amount deposited (in Wei)
    uint256 public approvalCount;          // Count of unique approvals (max 3)
    bool public released;                  // Prevents double payout

    mapping(address => bool) public hasApproved; // Track who has approved

    // ==================
    // Modifiers
    // ==================

    modifier onlyParticipant() {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "MultiSignatureEscrow: Caller is not a participant"
        );
        _;
    }

    // ==================
    // Constructor
    // ==================

    /**
     * @dev Initializes the escrow with three fixed roles.
     * @param _buyer Address of the buyer.
     * @param _seller Address of the seller.
     * @param _mediator Address of the neutral mediator.
     */
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Buyer cannot be zero address");
        require(_seller != address(0), "Seller cannot be zero address");
        require(_mediator != address(0), "Mediator cannot be zero address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "All addresses must be distinct");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    // ==================
    // Deposit Function
    // ==================

    /**
     * @dev Allows the buyer to deposit Ether into escrow.
     *      Can only be called once and only by the buyer.
     */
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(depositAmount == 0, "Deposit already made");
        require(msg.value > 0, "Deposit amount must be greater than zero");

        depositAmount = msg.value;
        emit Deposit(buyer, msg.value);
    }

    // ==================
    // Approval Function
    // ==================

    /**
     * @dev Allows any participant (buyer, seller, or mediator) to approve release.
     *      Each party can approve only once.
     */
    function approveRelease() external onlyParticipant {
        require(!released, "Funds already released");
        require(!hasApproved[msg.sender], "Already approved");

        hasApproved[msg.sender] = true;
        approvalCount++;

        emit Approval(msg.sender, approvalCount);
    }

    // ==================
    // Finalize Release
    // ==================

    /**
     * @dev Transfers escrowed funds to the seller if at least 2 approvals exist.
     *      Can be called by anyone (e.g., frontend, participant, bot).
     */
    function finalizeRelease() external {
        require(!released, "Funds already released");
        require(approvalCount >= 2, "At least two approvals required");
        require(depositAmount > 0, "No deposit made");

        released = true;

        (bool sent, ) = seller.call{value: depositAmount}("");
        require(sent, "Failed to send Ether to seller");

        emit FundsReleased(seller, depositAmount);
    }

    // ==================
    // View Function
    // ==================

    /**
     * @dev Returns the current state of the escrow.
     * @return "Pending" if <2 approvals and not released.
     *         "Approved" if ≥2 approvals but not yet released.
     *         "Funds Released" if payout completed.
     */
    function getEscrowStatus() external view returns (string memory) {
        if (released) {
            return "Funds Released";
        } else if (approvalCount >= 2) {
            return "Approved";
        } else {
            return "Pending";
        }
    }

    // ==================
    // Fallback / Receive
    // ==================

    /**
     * @dev Reject accidental Ether transfers after initial deposit.
     */
    receive() external payable {
        revert("MultiSignatureEscrow: Use deposit() to fund escrow");
    }
}