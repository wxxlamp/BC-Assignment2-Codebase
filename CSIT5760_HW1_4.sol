pragma solidity ^0.8.20;

contract ThreePartyEscrow {
    enum EscrowState { Pending, Approved, FundsReleased }

    address public buyer;
    address public seller;
    address public mediator;
    uint256 public depositAmount;
    uint256 public approvalCount;
    // Stores whether an actor has voted or not yet
    mapping(address => bool) public hasApproved;

    EscrowState public state;

    event DepositReceived(address indexed buyer, uint256 amount);
    event ApprovalReceived(address indexed approver);
    event FundsReleased(address indexed seller, uint256 amount);

    // Prevents unrelated parties to calling the functions
    modifier onlyParticipants() {
        require(
            msg.sender == buyer ||
            msg.sender == seller ||
            msg.sender == mediator,
            "Only participants can call this"
        );
        _;
    }

    // Prevents reapproving
    modifier notAlreadyApproved() {
        require(!hasApproved[msg.sender], "Already approved");
        _;
    }

    // Checks for state transitions
    modifier inState(EscrowState _state) {
        require(state == _state, "Invalid state");
        _;
    }

    constructor(address _buyer, address _seller, address _mediator) {
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        state = EscrowState.Pending;
    }

    function deposit() external payable inState(EscrowState.Pending) {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(msg.value > 0, "Deposit amount must be > 0");

        // deposits amount to the contract
        depositAmount = msg.value;
        emit DepositReceived(msg.sender, msg.value);
    }

    function approveRelease()
        external
        onlyParticipants
        notAlreadyApproved
        inState(EscrowState.Pending)
    {
        // Records approval of actors
        hasApproved[msg.sender] = true;
        approvalCount++;

        emit ApprovalReceived(msg.sender);

        // Funds not released immediately, but is registered to be ready for release by setting state
        if (approvalCount >= 2) {
            state = EscrowState.Approved;
        }
    }

    function finalizeRelease()
        external
        inState(EscrowState.Approved)
    {
        // Records release state
        state = EscrowState.FundsReleased;
        // transfer funds
        payable(seller).transfer(depositAmount);
        emit FundsReleased(seller, depositAmount);
    }

    function getEscrowStatus() external view returns (string memory) {
        if (state == EscrowState.Pending) {
            return "Pending";
        } else if (state == EscrowState.Approved) {
            return "Approved";
        } else {
            return "Funds Released";
        }
    }
}