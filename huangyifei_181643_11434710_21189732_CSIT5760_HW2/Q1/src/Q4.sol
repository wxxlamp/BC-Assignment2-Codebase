// SPDX-License-Identifier: MIT
// Question 4: Multi-Signature Escrow System
// HUANG Yifei - 21189732
pragma solidity ^0.8.20;

contract escrowSystem {

    address public buyer;
    address public seller;
    address public mediator;
    uint public amount;
    bool public buyerApproved;
    bool public sellerApproved;
    bool public mediatorApproved;
    uint8 public approved_count;
    string public status;

    event pending(uint256 timestampOfPending);
    event buyerApproval(uint256 timestampOfApproval);
    event sellerApproval(uint256 timestampOfApproval);
    event mediatorApproval(uint256 timestampOfApproval);
    event Approved(uint256 timestampOfApproval);
    event fundsReleased(uint256 timestampOfRelease);

    constructor(address _buyer, address _seller, address _mediator) {
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
        status = "No deposit";
    }

    function deposit() public payable {
        require(msg.sender == buyer, "Only the buyer can deposit funds.");
        require(msg.value > 0, "Deposit amount must be greater than 0.");
        amount += msg.value;
        status = "Pending";
        emit pending(block.timestamp);
    }

    function approveRelease() public {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "Not one of the three parties");
        if (msg.sender == buyer) {
            require(buyerApproved == false, "Buyer already approved, do not approve again.");
            buyerApproved = true;
            approved_count += 1;
            emit buyerApproval(block.timestamp);
        } else if (msg.sender == seller) {
            require(sellerApproved == false, "Seller already approved, do not approve again.");
            sellerApproved = true;
            approved_count += 1;
            emit sellerApproval(block.timestamp);
        } else if (msg.sender == mediator) {
            require(mediatorApproved == false, "Mediator already approved, do not approve again.");
            mediatorApproved = true;
            approved_count += 1;
            emit mediatorApproval(block.timestamp);
        }
        if(approved_count >= 2){
            status = "Approved";
            emit Approved(block.timestamp);
            finalizeRelease();
        }
    }

    function finalizeRelease() public {
        status = "Funds Released";
        emit fundsReleased(block.timestamp);
        payable(seller).transfer(amount); // Transfer the funds to the seller
    }

    function getEscrowStatus() public view returns (string memory) {
        return status;
    }


}