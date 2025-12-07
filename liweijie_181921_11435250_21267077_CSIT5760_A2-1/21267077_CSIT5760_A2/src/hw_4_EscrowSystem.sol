// SPDX-License-Identifier: MIT
pragma solidity 0.8.21; //fix:change ^ to exact version

contract EscrowSystem{//fix:escrowSystem -> EscrowSystem
    //fix:add immutable 
    address immutable  private buyer;
    address immutable  private seller;
    address immutable private mediator;
    string private status;
    uint256 EscrowDeposit;
    mapping(address => bool) private approve;
    uint256 private approveCount;
    bool private fundsReleased;
    event Deposit(address buyer,uint256 amount);
    event Approve(address approver);
    event FinalizeRelease(address seller,uint256 amount);
    constructor(address _buyer,address _seller,address _mediator){
        //fix : add require for zero address
        require(_buyer != address(0));
        require(_seller != address(0));
        require(_mediator != address(0));
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        EscrowDeposit=0;
        status="Pending";
    }
    function deposit()public payable{ // update:external->public
        require(msg.sender==buyer,"Only buyer can deposit.");
        require(EscrowDeposit==0,"Already deposited.");
        require(msg.value > 0, "Must send Ether.");
        EscrowDeposit = msg.value;
        emit Deposit(msg.sender, msg.value);
    }
    function approveRelease()public {//update:external->public
        require(msg.sender==buyer||msg.sender==seller||msg.sender==mediator,"Only buer,seller or mediator can approve.");
        require(!approve[msg.sender],"Already approved.");
        require(!fundsReleased, "Funds already released");
        approveCount++;
        approve[msg.sender]=true;
        if(approveCount>=2){
            status="Approved";
        }
        emit Approve(msg.sender);
    }
    function finalizeRelease()public {//update:external->public
        require(approveCount>=2,"Need at least two approvals.");
        require(!fundsReleased,"Already finalize released");
        // payable(seller).transfer(EscrowDeposit);
        status="Funds Released";
        fundsReleased=true;
        emit FinalizeRelease(seller,EscrowDeposit);
        //fix: use call instead of transfer
        (bool success, ) = payable(seller).call{value: EscrowDeposit}("");
        require(success, "Transfer failed");
    }
    function getEscrowStatus()public view returns(string memory) { //update:external->public
        return  status;
    }
    // ------------------ Getters update------------------

    function getBuyer() public view returns (address) {
        return buyer;
    }

    function getSeller() public view returns (address) {
        return seller;
    }

    function getMediator() public view returns (address) {
        return mediator;
    }

    function getEscrowDeposit() public view returns (uint256) {
        return EscrowDeposit;
    }
    //fix:_addr -> addr
    function getApprove(address addr) public view returns (bool) {
        return approve[addr];
    }

    function getApproveCount() public view returns (uint256) {
        return approveCount;
    }

    function isFundsReleased() public view returns (bool) {
        return fundsReleased;
    }
}