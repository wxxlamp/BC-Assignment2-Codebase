// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;
// FIX (Slither): Avoid ^0.8.20 due to known severe compiler issues.

contract MultiSignatureEscrow {
    // FIX (Slither): These addresses are set only once in the constructor → mark as immutable.
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;

    uint256 public amount;         // total escrowed amount (funded by buyer)
    bool public isFunded;
    bool public isReleased;
    bool public isRefunded;

    bool public buyerApproved;
    bool public sellerApproved;
    bool public mediatorApproved;

    // Events (Slither referenced Released(seller, amount))
    event Deposited(address indexed from, uint256 amount);
    event Approved(address indexed by);
    event Released(address indexed to, uint256 amount);
    event Refunded(address indexed to, uint256 amount);

    // Simple reentrancy guard (Slither reported reentrancy in finalizeRelease)
    bool private locked;

    modifier nonReentrant() {
        require(!locked, "ReentrancyGuard: reentrant call");
        locked = true;
        _;
        locked = false;
    }

    modifier onlyBuyer() {
        require(msg.sender == buyer, "Only buyer");
        _;
    }

    modifier onlyMediator() {
        require(msg.sender == mediator, "Only mediator");
        _;
    }

    modifier onlyParticipant() {
        require(
            msg.sender == buyer ||
            msg.sender == seller ||
            msg.sender == mediator,
            "Not a participant"
        );
        _;
    }

    constructor(
        address _buyer,
        address _seller,
        address _mediator
    ) payable {
        require(_buyer != address(0), "Invalid buyer");
        require(_seller != address(0), "Invalid seller");
        require(_mediator != address(0), "Invalid mediator");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;

        if (msg.value > 0) {
            amount += msg.value;
            isFunded = true;
            emit Deposited(msg.sender, msg.value);
        }
    }

    // Allow buyer to deposit funds into the escrow.
    function deposit() external payable onlyBuyer {
        require(!isReleased && !isRefunded, "Escrow already finalized");
        require(msg.value > 0, "No ETH sent");

        amount += msg.value;
        isFunded = true;

        emit Deposited(msg.sender, msg.value);
    }

    // Each participant can approve the release.
    function approveRelease() external onlyParticipant {
        if (msg.sender == buyer) {
            buyerApproved = true;
        } else if (msg.sender == seller) {
            sellerApproved = true;
        } else if (msg.sender == mediator) {
            mediatorApproved = true;
        }

        emit Approved(msg.sender);
    }

    // Finalize the release of funds to the seller once all approvals are in place.
    // Slither findings:
    //  - Reentrancy in finalizeRelease
    //  - Low-level call to seller
    function finalizeRelease() external nonReentrant {
        require(isFunded, "No funds in escrow");
        require(!isReleased && !isRefunded, "Escrow already finalized");
        require(
            buyerApproved && sellerApproved && mediatorApproved,
            "Not fully approved"
        );

        // FIX (Slither: reentrancy via CEI):
        // Effects first: mark as released and clear funding state.
        isReleased = true;
        isFunded = false;

        uint256 amountToSend = address(this).balance;

        // FIX (Slither: low-level call):
        // Replace "address(seller).call{value: amount}()" with transfer.
        payable(seller).transfer(amountToSend);

        emit Released(seller, amountToSend);
    }

    // Optional: mediator can trigger a refund to buyer instead of releasing to seller.
    function refundBuyer() external onlyMediator nonReentrant {
        require(isFunded, "No funds in escrow");
        require(!isReleased && !isRefunded, "Escrow already finalized");

        isRefunded = true;
        isFunded = false;

        uint256 amountToSend = address(this).balance;
        payable(buyer).transfer(amountToSend);

        emit Refunded(buyer, amountToSend);
    }
}
