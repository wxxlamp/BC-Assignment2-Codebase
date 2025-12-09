// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/// @title Three-Party Escrow Contract
/// @notice This contract facilitates secure transactions between a buyer, seller, and mediator.
/// @dev Implements a multi-signature escrow system with consensus-based fund release.

enum EscrowStatus {
    Pending, /// @dev Initial state, awaiting deposit and approvals.
    Approved, /// @dev Funds approved for release by consensus.
    FundsReleased
} /// @dev Funds successfully transferred to the seller.

interface IThreePartyEscrow {
    /**
     * @notice Deposit funds into the escrow.
     * @dev Only callable by the buyer.
     */
    function deposit() external payable;

    /**
     * @notice Approve the release of funds.
     * @dev Can be called by buyer, seller, or mediator, but only once per party.
     */
    function approveRelease() external;

    /**
     * @notice Finalize the release of funds to the seller.
     * @dev Requires consensus approval from at least two parties.
     */
    function finalizeRelease() external;

    /**
     * @notice Retrieve the current escrow status.
     * @return A string representation of the escrow status.
     */
    function getEscrowStatus() external view returns (string memory);
}

contract ThreePartyEscrow is IThreePartyEscrow {
    address public immutable buyer; /// @dev Address of the buyer.
    address payable public immutable seller; /// @dev Address of the seller.
    address public immutable mediator; /// @dev Address of the mediator.
    uint256 public amount; /// @dev Total amount held in escrow.

    bool public buyerApproved; /// @dev Approval status of the buyer.
    bool public mediatorApproved; /// @dev Approval status of the mediator.
    bool public sellerApproved; /// @dev Approval status of the seller.

    EscrowStatus public status; /// @dev Current status of the escrow.

    /**
     * @dev Modifier to restrict access to the buyer.
     */
    modifier onlyBuyer() {
        require(msg.sender == buyer, "Only buyer can call this function");
        _;
    }

    /**
     * @dev Modifier to restrict access to the three parties involved.
     */
    modifier onlyParties() {
        require(
            msg.sender == buyer ||
                msg.sender == seller ||
                msg.sender == mediator,
            "Only buyer, seller, or mediator can call this function"
        );
        _;
    }

    /**
     * @dev Modifier to ensure a party has not already approved the release.
     * @param party The address of the party to check.
     */
    modifier onlyPartyNotApproved(address party) {
        require(
            (party == buyer && !buyerApproved) ||
                (party == mediator && !mediatorApproved) ||
                (party == seller && !sellerApproved),
            "Funds already approved for release"
        );
        _;
    }

    /**
     * @dev Modifier to ensure funds are approved for release.
     */
    modifier onlyApproved() {
        require(
            status == EscrowStatus.Approved || isConsensusReached(),
            "Funds not approved for release"
        );
        _;
    }

    /**
     * @dev Modifier to ensure the escrow is in a pending state.
     */
    modifier onlyPending() {
        require(status == EscrowStatus.Pending, "Escrow is not pending");
        _;
    }

    event Deposit(address indexed from, uint256 amount); /// @dev Emitted when funds are deposited.
    event Approval(address indexed by); /// @dev Emitted when a party approves the release of funds.
    event StatusChange(EscrowStatus newStatus); /// @dev Emitted when the escrow status changes.
    event ReleaseFinalized(address indexed to, uint256 amount, bool success); /// @dev Emitted when funds are released to the seller.

    /**
     * @notice Constructor to initialize the escrow contract.
     * @param _buyer Address of the buyer.
     * @param _seller Address of the seller.
     * @param _mediator Address of the mediator.
     */
    constructor(address _buyer, address payable _seller, address _mediator) {
        require(_buyer != address(0), "buyer zero address");
        require(_seller != address(0), "seller zero address");
        require(_mediator != address(0), "mediator zero address");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        status = EscrowStatus.Pending;
    }

    /**
     * @notice Deposit funds into the escrow.
     * @dev Only callable by the buyer when the escrow is pending.
     */
    function deposit() external payable override onlyBuyer onlyPending {
        amount += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    /**
     * @notice Approve the release of funds.
     * @dev Updates the approval status of the caller and checks for consensus.
     */
    function approveRelease()
        external
        override
        onlyParties
        onlyPending
        onlyPartyNotApproved(msg.sender)
    {
        if (msg.sender == buyer) {
            buyerApproved = true;
        } else if (msg.sender == mediator) {
            mediatorApproved = true;
        } else if (msg.sender == seller) {
            sellerApproved = true;
        } else {
            revert("Unauthorized approver");
        }
        emit Approval(msg.sender);

        if (isConsensusReached()) {
            status = EscrowStatus.Approved;
            emit StatusChange(status);
        }
    }

    /**
     * @notice Finalize the release of funds to the seller.
     * @dev Transfers funds to the seller if consensus is reached.
     */
    function finalizeRelease() external override onlyParties onlyApproved {
        uint256 payout = amount;

        // Effects: zero the escrow amount and update status before interaction
        amount = 0;
        status = EscrowStatus.FundsReleased;

        // Interaction: transfer funds to seller
        (bool success, ) = seller.call{value: payout}("");
        emit ReleaseFinalized(seller, payout, success);
        if (!success) {
            revert("Transfer to seller failed");
        }

        emit StatusChange(status);
    }

    /**
     * @notice Retrieve the current escrow status.
     * @return escrowStatus A string representation of the escrow status.
     */
    function getEscrowStatus() external view override returns (string memory) {
        return EscrowStatusToString(status);
    }

    /**
     * @dev Check if consensus has been reached for fund release.
     * @return True if at least two parties have approved, false otherwise.
     */
    function isConsensusReached() internal view returns (bool) {
        return
            (buyerApproved && mediatorApproved) ||
            (buyerApproved && sellerApproved) ||
            (mediatorApproved && sellerApproved);
    }

    /**
     * @dev Convert the escrow status enum to a string.
     * @param _status The escrow status enum value.
     * @return escrowStatus The string representation of the status.
     */
    function EscrowStatusToString(
        EscrowStatus _status
    ) internal pure returns (string memory) {
        if (_status == EscrowStatus.Pending) {
            return "Pending";
        } else if (_status == EscrowStatus.Approved) {
            return "Approved";
        } else if (_status == EscrowStatus.FundsReleased) {
            return "Funds Released";
        }

        revert("Unknown status");
    }
}
