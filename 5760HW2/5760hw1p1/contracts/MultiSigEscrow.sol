// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MultiSigEscrow {
    address public buyer;
    address public seller;
    address public mediator;

    uint256 public escrowAmount;
    uint8 public approvals;
    bool public released;

    mapping(address => bool) public hasApproved;

    event Deposited(address buyer, uint256 amount);
    event Approved(address by);
    event Released(uint256 amount);
    
    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0), "buyer is zero");
        require(_seller != address(0), "seller is zero");
        require(_mediator != address(0), "mediator is zero");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }


    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer");
        require(escrowAmount == 0, "Already deposited");
        escrowAmount = msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    function approveRelease() external {
        require(
            msg.sender == buyer || msg.sender == seller || msg.sender == mediator,
            "Not a participant"
        );
        require(!hasApproved[msg.sender], "Already approved");
        require(!released, "Already released");

        hasApproved[msg.sender] = true;
        approvals++;

        emit Approved(msg.sender);
    }

    function finalizeRelease() external {
        require(!released, "Already released");
        require(approvals >= 2, "Need >= 2 approvals");
        released = true;

        payable(seller).transfer(escrowAmount);

        emit Released(escrowAmount);
    }

    function getEscrowStatus() external view returns (string memory) {
        if (released) return "Funds Released";
        if (approvals >= 2) return "Approved";
        return "Pending";
    }
}
