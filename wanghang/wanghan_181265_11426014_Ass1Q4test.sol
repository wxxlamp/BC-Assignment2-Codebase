// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/EscrowSystem.sol";

contract TestEscrowSystem {
    EscrowSystem escrow;

    address buyer    = TestsAccounts.getAccount(0);
    address seller   = TestsAccounts.getAccount(1);
    address mediator = TestsAccounts.getAccount(2);
    address stranger = TestsAccounts.getAccount(3);

    function beforeAll() public {
        escrow = new EscrowSystem(buyer, seller, mediator);
    }

    function testInitialState() public {
        Assert.equal(escrow.buyer(), buyer, "Buyer wrong");
        Assert.equal(escrow.seller(), seller, "Seller wrong");
        Assert.equal(escrow.mediator(), mediator, "Mediator wrong");
        Assert.equal(escrow.fundsReleased(), false, "Should not be released");
    }

    /// #sender: account-0
    function testBuyerCanDeposit() public {
        escrow.deposit{value: 5 ether}();
        Assert.equal(escrow.depositAmount(), 5 ether, "Deposit failed");
    }

    /// #sender: account-1
    function testSellerCannotDeposit() public {
        try escrow.deposit{value: 1 ether}() {
            Assert.ok(false, "Seller should NOT deposit");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only buyer can deposit", "Wrong message");
        }
    }


    function testTwoApprovalsAutoRelease() public {
   
        escrow.approveRelease();  // buyer 批准

  
        escrow.approveRelease();

        Assert.equal(escrow.fundsReleased(), true, "Should auto release");
        Assert.equal(seller.balance, 5 ether, "Seller didn't get money");
    }

 
    function testMediatorPlusBuyerRelease() public {
        escrow = new EscrowSystem(buyer, seller, mediator);

        escrow.deposit{value: 3 ether}();
        escrow.approveRelease(); 

    
        escrow.approveRelease();

        Assert.equal(escrow.fundsReleased(), true, "Mediator + buyer should release");
    }


    function testStrangerCannotApprove() public {
        try escrow.approveRelease() {
            Assert.ok(false, "Stranger should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only buyer, seller or mediator can approve", "Wrong message");
        }
    }

    function testStatusFlow() public {
        escrow = new EscrowSystem(buyer, seller, mediator);

        Assert.equal(escrow.getEscrowStatus(), "Pending", "Initial wrong");

        /// #sender: account-0
        escrow.deposit{value: 1 ether}();
        Assert.equal(escrow.getEscrowStatus(), "Pending", "After deposit");

        /// #sender: account-0
        escrow.approveRelease();

        /// #sender: account-1
        escrow.approveRelease();

        Assert.equal(escrow.getEscrowStatus(), "Funds Released", "Final wrong");
    }
}