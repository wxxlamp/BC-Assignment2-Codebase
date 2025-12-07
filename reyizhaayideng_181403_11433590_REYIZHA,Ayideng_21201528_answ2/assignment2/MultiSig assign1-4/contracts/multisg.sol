// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

/**
 * @title Multi-Signature Escrow Contract
 * @dev A secure escrow system requiring 2/3 approvals (buyer, seller, mediator) to release funds.
 *      Supports both ETH and ERC20 tokens with timeout refunds and mediator fees.
 */
contract MultiSigEscrow is ReentrancyGuard {
    using SafeMath for uint256;

    // Escrow states
    enum EscrowState { Pending, Approved, Released, Refunded }

    // Participant roles
    address public buyer;
    address public seller;
    address public mediator;

    // Escrowed assets
    uint256 public depositAmount;       // ETH amount
    IERC20 public token;               // ERC20 token contract
    uint256 public tokenAmount;        // Token amount

    // Escrow status
    EscrowState public state;
    uint256 public depositTime;
    uint256 public constant TIMEOUT = 30 days;  // 30-day timeout period
    uint256 public constant MEDIATOR_FEE_PERCENT = 1;  // 1% mediator fee

    // Approval tracking
    mapping(address => bool) public hasApproved;  // Track who has approved
    uint256 public approvalCount;                  // Total approvals received

    // Events for transparency
    event Deposited(address indexed by, uint256 amount, bool isToken);
    event Approved(address indexed approver, uint256 totalApprovals, string reason, bytes32 indexed txHash);
    event Released(address indexed to, uint256 amount, bool isToken);
    event Refunded(address indexed to, uint256 amount, bool isToken);
    event MediatorFeePaid(address indexed mediator, uint256 feeAmount);

    // Access control modifiers
    modifier onlyBuyer() {
        require(msg.sender == buyer, "Not buyer");
        _;
    }

    modifier onlySeller() {
        require(msg.sender == seller, "Not seller");
        _;
    }

    modifier onlyMediator() {
        require(msg.sender == mediator, "Not mediator");
        _;
    }

    modifier onlyParticipant() {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Not a participant"
        );
        _;
    }

    modifier notExpired() {
        require(block.timestamp < depositTime + TIMEOUT, "Escrow expired");
        _;
    }

    modifier inState(EscrowState _state) {
        require(state == _state, "Invalid state");
        _;
    }

    /**
     * @dev Initializes the escrow with participant addresses and token contract
     * @param _buyer Buyer's address
     * @param _seller Seller's address
     * @param _mediator Mediator's address
     * @param _token ERC20 token contract address (0x0 for ETH-only escrow)
     */
    constructor(
        address _buyer,
        address _seller,
        address _mediator,
        address _token
    ) {
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        token = IERC20(_token);
        state = EscrowState.Pending;
    }

    // === Deposit Functions ===

    /**
     * @dev Allows buyer to deposit ETH into escrow
     * @notice Can only be called once by the buyer
     */
    function deposit() external payable onlyBuyer inState(EscrowState.Pending) notExpired {
        require(msg.value > 0, "Amount must be > 0");
        require(depositAmount == 0, "Already deposited");

        depositAmount = msg.value;
        depositTime = block.timestamp;
        emit Deposited(msg.sender, msg.value, false);
    }

    /**
     * @dev Allows buyer to deposit ERC20 tokens into escrow
     * @param amount Token amount to deposit
     */
    function depositToken(uint256 amount) external onlyBuyer inState(EscrowState.Pending) notExpired {
        require(amount > 0, "Amount must be > 0");
        require(tokenAmount == 0, "Already deposited");
        require(token.transferFrom(msg.sender, address(this), amount), "Transfer failed");

        tokenAmount = amount;
        depositTime = block.timestamp;
        emit Deposited(msg.sender, amount, true);
    }

    // === Approval Functions ===

    /**
     * @dev Allows any participant to approve fund release
     * @param reason Reason for approval (recorded in event)
     */
    function approveRelease(string memory reason) external onlyParticipant inState(EscrowState.Pending) notExpired {
        require(!hasApproved[msg.sender], "Already approved");

        hasApproved[msg.sender] = true;
        approvalCount++;
        emit Approved(msg.sender, approvalCount, reason, keccak256(abi.encodePacked(block.number, tx.origin)));

        // Automatically transition to Approved state when threshold met
        if (approvalCount >= 2) {
            state = EscrowState.Approved;
        }
    }

    // === Release Functions ===

    /**
     * @dev Releases ETH to seller and mediator fee after approval
     * @notice Requires 2/3 approvals and can only be called once
     */
    function finalizeRelease() external nonReentrant inState(EscrowState.Approved) {
        uint256 mediatorFee = depositAmount.mul(MEDIATOR_FEE_PERCENT).div(100);
        uint256 sellerAmount = depositAmount.sub(mediatorFee);

        payable(seller).transfer(sellerAmount);
        payable(mediator).transfer(mediatorFee);

        state = EscrowState.Released;
        emit Released(seller, sellerAmount, false);
        emit MediatorFeePaid(mediator, mediatorFee);
    }

    /**
     * @dev Releases ERC20 tokens to seller and mediator after approval
     */
    function finalizeTokenRelease() external nonReentrant inState(EscrowState.Approved) {
        uint256 mediatorFee = tokenAmount.mul(MEDIATOR_FEE_PERCENT).div(100);
        uint256 sellerAmount = tokenAmount.sub(mediatorFee);

        require(token.transfer(seller, sellerAmount), "Transfer failed");
        require(token.transfer(mediator, mediatorFee), "Transfer failed");

        state = EscrowState.Released;
        emit Released(seller, sellerAmount, true);
        emit MediatorFeePaid(mediator, mediatorFee);
    }

    // === Refund Function ===

    /**
     * @dev Allows buyer to refund if escrow expires without approvals
     * @notice Can only be called after timeout period
     */
    function refund() external nonReentrant {
        require(block.timestamp > depositTime + TIMEOUT, "Not timed out");
        require(state == EscrowState.Pending, "Invalid state");

        if (depositAmount > 0) {
            payable(buyer).transfer(depositAmount);
            emit Refunded(buyer, depositAmount, false);
        } else if (tokenAmount > 0) {
            require(token.transfer(buyer, tokenAmount), "Transfer failed");
            emit Refunded(buyer, tokenAmount, true);
        }

        state = EscrowState.Refunded;
    }

    // === View Functions ===

    /**
     * @dev Returns current escrow status as string
     * @return Status string ("Pending", "Approved", "Funds Released", or "Refunded")
     */
    function getEscrowStatus() external view returns (string memory) {
        if (state == EscrowState.Pending) return "Pending";
        else if (state == EscrowState.Approved) return "Approved";
        else if (state == EscrowState.Released) return "Funds Released";
        else return "Refunded";
    }

    /**
     * @dev Prevents accidental ETH transfers to contract
     * @notice Reverts all direct ETH transfers not using deposit()
     */
    receive() external payable {
        revert("Use deposit() instead");
    }
}