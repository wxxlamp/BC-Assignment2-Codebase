// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract Escrow {
    // Participant addresses
    address public immutable buyers;
    address public immutable sellers;
    address public immutable mediators;

    // Escrow state variables
    uint256 public escrowBalance;
    uint8 public totalApprovals;
    bool public released;

    // Approval tracking
    mapping(address => bool) public hasApproved;

    // Escrow states
    enum EscrowStatus {
        Pending,
        Approved,
        FundsReleased
    }
    EscrowStatus public state;

    // Events for external auditing
    event Deposited(address indexed buyer, uint256 amount);
    event Approved(address indexed by, uint8 totalApprovals);
    event Released(address indexed to, uint256 amount);

    constructor(address buyer, address seller, address mediator) {
        require(buyer != address(0), "Invalid buyer address");
        require(seller != address(0), "Invalid seller address");
        require(mediator != address(0), "Invalid mediator address");
        require(
            buyer != seller && buyer != mediator && seller != mediator,
            "All participants must have unique addresses"
        );

        buyers = buyer;
        sellers = seller;
        mediators = mediator;
        state = EscrowStatus.Pending;
    }

    // Restrict function access to only the three participants
    modifier onlyParticipant() {
        require(
            msg.sender == buyers ||
            msg.sender == sellers ||
            msg.sender == mediators,
            "Only participants"
        );
        _;
    }

    modifier notReleased() {
        require(!released, "Escrow: funds already released");
        _;
    }

    // Allows buyer to deposit Ether
    function deposit() external payable notReleased {
        require(msg.sender == buyers, "Only buyer can deposit");
        require(msg.value > 0, "Deposit must be > 0");
        require(escrowBalance == 0, "Deposit already made");

        escrowBalance = msg.value;
        state = EscrowStatus.Pending;
        emit Deposited(msg.sender, msg.value);
    }

    // Buyer, seller, or mediator may call approveRelease; each once
    function approveRelease() external onlyParticipant notReleased {
        require(escrowBalance > 0, "No funds deposited");
        require(!hasApproved[msg.sender], "Already approved");
        require(state == EscrowStatus.Pending, "Escrow not pending");

        hasApproved[msg.sender] = true;
        totalApprovals++;

        emit Approved(msg.sender, totalApprovals);

        if (totalApprovals >= 2) {
            state = EscrowStatus.Approved;
        }
    }

    // Finalize release after approvals
    function finalizeRelease() external onlyParticipant notReleased {
        require(state == EscrowStatus.Approved, "Need 2 approvals");
        require(escrowBalance > 0, "No funds");
        require(totalApprovals >= 2, "Need 2 approvals");

        uint256 amount = escrowBalance;
        escrowBalance = 0;
        released = true;
        state = EscrowStatus.FundsReleased;

        emit Released(sellers, amount);

        _transferETH(sellers, amount);
    }

    function _transferETH(address to, uint256 amount) private {
        payable(to).transfer(amount);
    }

    function getEscrowStatus() external view returns (string memory) {
        if (state == EscrowStatus.FundsReleased) return "Funds Released";
        if (state == EscrowStatus.Approved) return "Approved";
        return "Pending";
    }
}
