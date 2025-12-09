//
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract EscrowSystem{

    event CreateEscrow(uint256 EscrowId, address indexed buyer, address indexed seller, address indexed mediator);
    event Approves(address indexed sender, uint256 escrow);
    event Deposit(address indexed sender, uint256 escrow,uint256 amount);
    event FundsRelease(address indexed sender, uint256 escrow);
    event Cancel(uint256 escrowId);

    struct escrow{
        address buyer;
        address seller;
        address mediator;
        uint256 deposit;
        bool buyerApproved;
        bool sellerApproved;
        bool mediatorApproved;
    }
    enum escrowStatus{
        pending,
        deposited,
        approved,
        funds_released,
        cancelled
    }
    address public owner;
    uint256 public escrows_count;

    mapping(uint256 => escrow) public escrows;


    mapping(uint256 => escrowStatus) public escrow_status;

    modifier onlyOwner(){
        require(msg.sender==owner);
        _;
    }

    modifier validEscrow(uint256 escrowId) {
        require(escrowId > 0 && escrowId <= escrows_count, "Invalid escrow ID");
        _;
    }

    constructor(){
        owner = msg.sender;
        escrows_count=0;
    }

    function createEscrow(address buyer, address seller, address mediator) public onlyOwner returns(uint256){
        require(buyer != address(0) && seller != address(0) && mediator != address(0), "Invalid address");
        require(buyer != seller && buyer != mediator && seller != mediator, "Duplicate addresses");

        escrows_count++;
        uint256 newEscrowId = escrows_count;

        escrows[newEscrowId]=escrow(buyer,seller,mediator,0,false,false,false);
        escrow_status[newEscrowId]=escrowStatus.pending;

        emit CreateEscrow(newEscrowId,buyer, seller, mediator);

        return newEscrowId;

    }

    //escrow in pending status i.e. no deposited money can be cancelled
    function cancelEscrow(uint256 escrowId) public validEscrow(escrowId){
        require(escrows[escrowId].buyer==msg.sender,"Only buyer can cancel");
        require(escrow_status[escrowId]==escrowStatus.pending,"Escrow not in pending state");

        escrow_status[escrowId]=escrowStatus.cancelled;

        emit Cancel(escrowId);
    }

    //buyer deposit money in pending state or add money in deposited state 
    function deposit(uint256 escrowId) public payable validEscrow(escrowId) {
        escrow storage e = escrows[escrowId];
        escrowStatus status = escrow_status[escrowId];

        require(e.buyer==msg.sender,"Only buyer can deposit");
        require(status==escrowStatus.pending
        || status==escrowStatus.deposited,"Escrow not in pending or deposited state");
        require(msg.value > 0, "No funds sent");


        e.deposit += msg.value;
        
        escrow_status[escrowId] = escrowStatus.deposited;

        emit Deposit(msg.sender,escrowId,msg.value);
    }

    function approveRelease(uint256 escrowId) public validEscrow(escrowId){
         escrow storage e = escrows[escrowId];
         
        require(escrow_status[escrowId]==escrowStatus.deposited,"Escrow not in deposited state");
        require(e.buyer==msg.sender || e.seller==msg.sender || e.mediator==msg.sender,"Not a valid participant");
        
        if (msg.sender == e.buyer && !e.buyerApproved) {
            e.buyerApproved = true;
        } 
        else if (msg.sender == e.seller && !e.sellerApproved) {
            e.sellerApproved = true;
        } 
        else if (msg.sender == e.mediator && !e.mediatorApproved) {
            e.mediatorApproved = true;
        } 
        else {
            revert("Already approved or invalid sender");
        }

        emit Approves(msg.sender,escrowId);

        uint8 approvalCount = 0;
        if (e.buyerApproved) approvalCount++;
        if (e.sellerApproved) approvalCount++;
        if (e.mediatorApproved) approvalCount++;

        // Require at least 2 out of 3 approvals
        if (approvalCount >= 2) {
            escrow_status[escrowId] = escrowStatus.approved;
            _finalizeRelease(escrowId);
        }
    }

    function _finalizeRelease(uint256 escrowId) internal {
        escrow storage e = escrows[escrowId];

        require(escrow_status[escrowId]==escrowStatus.approved,"Escrow not approved");
        require(e.deposit>0,"no deposit");

        uint256 amountToSend = e.deposit;
        e.deposit = 0; 
        escrow_status[escrowId]=escrowStatus.funds_released;
        emit FundsRelease(msg.sender,escrowId);
        
        (bool success, ) = payable(e.seller).call{value: amountToSend}("");
        require(success, "Transfer failed");
        

        
    }

    function getEscrowStatus(uint256 escrowId) public view returns(escrowStatus){
        return escrow_status[escrowId];
    }

    function getEscrowInfo(uint256 escrowId) public view returns (
                                                                address _buyer,
                                                                address _seller,
                                                                address _mediator,
                                                                uint256 _deposit,
                                                                escrowStatus _status,
                                                                bool _buyerApproved,
                                                                bool _sellerApproved,
                                                                bool _mediatorApproved)
    {
        escrow storage e = escrows[escrowId];
        return (
            e.buyer,
            e.seller,
            e.mediator,
            e.deposit,
            escrow_status[escrowId],
            e.buyerApproved,
            e.sellerApproved,
            e.mediatorApproved
        );
    }

}