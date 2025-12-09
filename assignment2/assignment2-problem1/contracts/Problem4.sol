// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26; 
/**
 * ✔ FIX (V4): Updated Solidity version to ^0.8.26
 */

/// @title Three-party Multi-Signature Escrow (Problem 4)
/// @author Zhuang Yuting
/// @notice Buyer deposits funds; any two of buyer/seller/mediator can release funds to seller.
contract Escrow {
    /**
     * ✔ FIX (V5): Roles should be immutable
     */
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;

    uint256 public depositedAmount;
    bool public fundsReleased;

    mapping(address => bool) public approved;
    uint256 public approvalCount;

    event Deposited(address indexed from, uint256 amount);
    event Approval(address indexed by);
    event FundsReleased(address indexed to, uint256 amount);

    /**
     * ✔ FIX (V2): Add reentrancy lock
     */
    bool private locked;
    modifier nonReentrant() {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    modifier onlyParty() {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Not a party"
        );
        _;
    }

    constructor(address _buyer, address _seller, address _mediator) {
        require(
            _buyer != address(0) && _seller != address(0) && _mediator != address(0),
            "Zero address not allowed"
        );

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        fundsReleased = false;
    }

    /// @notice Buyer deposits Ether into escrow
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(msg.value > 0, "Must deposit > 0");

        depositedAmount += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Party approves release (each only once)
    function approveRelease() external onlyParty {
        require(!fundsReleased, "Funds already released");
        require(!approved[msg.sender], "Already approved");

        approved[msg.sender] = true;
        approvalCount += 1;

        emit Approval(msg.sender);
    }

    /// @notice Finalize release when >= 2 approvals. Sends funds to seller.
    function finalizeRelease() external nonReentrant {
        require(!fundsReleased, "Already finalized");
        require(approvalCount >= 2, "Not enough approvals");

        // ✔ FIX (V2): CEI pattern + reentrancy lock
        fundsReleased = true;
        uint256 amount = depositedAmount;
        depositedAmount = 0;

        (bool success, ) = payable(seller).call{value: amount}("");
        require(success, "Transfer failed");

        emit FundsReleased(seller, amount);
    }

    /// @notice Get escrow status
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
