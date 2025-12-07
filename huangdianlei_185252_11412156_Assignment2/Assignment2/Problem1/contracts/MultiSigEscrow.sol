// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title Multi-Signature Escrow System
 * 3-party escrow between buyer, seller and mediator.
 *         Funds are released only when any 2 of the 3 approve.
 */
contract MultiSigEscrow {
    // Roles
    address public buyer;
    address public seller;
    address public mediator;

    // Escrow state
    uint256 public escrowAmount;
    bool public isDeposited;
    bool public isReleased;

    // Approvals: each party can approve at most once
    mapping(address => bool) public hasApproved;
    uint8 public approvalsCount;

    // Events
    event Deposited(address indexed buyer, uint256 amount);
    event ReleaseApproved(address indexed approver, uint8 totalApprovals);
    event FundsReleased(address indexed seller, uint256 amount);

    /**
     * @notice Initialize participant roles.
     */
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "Buyer is zero");
        require(_seller != address(0), "Seller is zero");
        require(_mediator != address(0), "Mediator is zero");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    /**
     * Buyer sends Ether to the contract; value stored as escrow.
     */
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer");
        require(!isDeposited, "Already deposited");
        require(msg.value > 0, "Zero deposit");

        escrowAmount = msg.value;
        isDeposited = true;

        emit Deposited(msg.sender, msg.value);
    }

    /**
     * Buyer, seller or mediator approves release; each only once.
     */
    function approveRelease() external {
        require(isDeposited, "No escrow");
        require(!isReleased, "Already released");
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Not participant"
        );
        require(!hasApproved[msg.sender], "Already approved");

        hasApproved[msg.sender] = true;
        approvalsCount += 1;

        emit ReleaseApproved(msg.sender, approvalsCount);
    }

    /**
     * @notice Transfers escrow to seller once at least two unique approvals exist.
     */
    function finalizeRelease() external {
        require(isDeposited, "No escrow");
        require(!isReleased, "Already released");
        require(approvalsCount >= 2, "Need >= 2 approvals");

        isReleased = true;                 // effects
        uint256 amount = escrowAmount;
        escrowAmount = 0;

        (bool ok, ) = payable(seller).call{value: amount}(""); // interaction
        require(ok, "Transfer failed");

        emit FundsReleased(seller, amount);
    }

    /**
     * Returns current escrow status string.
     *         "Pending", "Approved", or "Funds Released".
     */
    function getEscrowStatus() external view returns (string memory) {
        if (isReleased) {
            return "Funds Released";
        } else if (isDeposited && approvalsCount >= 2) {
            return "Approved";
        } else {
            return "Pending";
        }
    }
}