// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/escrow_system.sol";

contract EscrowSystemTest is EscrowSystem {
    
    address buyer; 
    address seller;
    address mediator;
    address buyer2;
    

    function beforeAll() public {
        //test accounts
        buyer = address(this);
        seller = TestsAccounts.getAccount(1);
        mediator = TestsAccounts.getAccount(2);
        buyer2 = TestsAccounts.getAccount(3);
        
        //set owner
        owner = msg.sender;
        

    }

    //TEST1: test create escrow
    function testCreateEscrow() public {
        //create escrow1 
        createEscrow(buyer, seller, mediator);
        //check status should be pending
        Assert.equal(
            uint(this.getEscrowStatus(1)), 
            uint(escrowStatus.pending), 
            "Initial status should be pending"
        );
        
        //check participater
        (address _buyer, address _seller, address _mediator, , , , , ) = getEscrowInfo(1);
        Assert.equal(_buyer, buyer, "Buyer address should match");
        Assert.equal(_seller, seller, "Seller address should match");
        Assert.equal(_mediator, mediator, "Mediator address should match");
    }

    //TEST2: test buyer deposit
    /// #sender: account-1
    /// #value: 1000000000000000000
    function testBuyerDeposit() public payable {
        //deposit
        this.deposit{value:msg.value}(1);
        
        //check escrow status aftre deposit
        (, , , uint256 deposit, escrowStatus status, , , ) = getEscrowInfo(1);
        Assert.equal(deposit, 1 ether, "Deposit amount should be 1 ether");
        Assert.equal(uint(status), uint(escrowStatus.deposited), "Status should be deposited");
    }

    // TEST3: test buyer approve
    function testBuyerApprove() public {
        this.approveRelease(1);
        
        (, , , , , bool buyerApproved, , ) = getEscrowInfo(1);
        Assert.equal(buyerApproved, true, "Buyer should be approved");
    }

    //TEST4: test seller approve
    /// #sender: account-1
    function testSellerApprove() public {
        approveRelease(1);
        
        (, , ,uint256 deposit, , , bool sellerApproved, ) = getEscrowInfo(1);
        Assert.equal(sellerApproved, true, "Seller should be approved");
        
        //after 2 person's approvals, the deposit should relaease
        Assert.equal(uint(getEscrowStatus(1)), uint(escrowStatus.funds_released), "Funds should be released after 2 approvals");
        Assert.equal(deposit,0,"Funds should be 0");
    }


    //TEST5: test buyer can cancel pending escrow
    //create
    function testCreateSecondEscrow() public {
        uint256 escrowId2 = createEscrow(buyer, seller, mediator);
        Assert.equal(escrowId2, 2, "Second escrow should have ID 2");
    }
    //cancel
    function testBuyerCanCancelPendingEscrow() public {
        this.cancelEscrow(2);
        //after cancellation, escrow status is cancelled
        Assert.equal(uint(getEscrowStatus(2)), uint(escrowStatus.cancelled), "Escrow should be cancelled");
    }

    //TEST6: non-buyer cancel should fail
    function testNonBuyerCancelShouldFail() public {
        //create escrow3
        uint256 escrowId3 = createEscrow(buyer2, seller, mediator);
        
        try this.cancelEscrow(escrowId3) {
            Assert.ok(false, "Only buyer should be able to cancel");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only buyer can cancel", "Should fail with correct error message");
        }
    }

    //TEST7: deposited escrow cannot be cancelled
    /// #value: 500000000000000000
    function testCannotCancelFundedEscrow() public payable {
        //create and deposit
        uint256 escrowId4 = createEscrow(buyer, seller, mediator);
        this.deposit{value: msg.value}(escrowId4);
        
        //should fail
        try this.cancelEscrow(escrowId4) {
            Assert.ok(false, "Should not be able to cancel funded escrow");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Escrow not in pending state", "Should fail with correct error message");
        }
    }

    
    //TEST8: test buyer + mediator to approve -- without seller
    function testBuyerMediatorApprovalPath_create() public {
        //create new escrow5
        createEscrow(buyer, seller, mediator);         
    }
    //deposit
    /// #value: 5000000000000
    function testBuyerMediatorApprovalPath_deposit() public payable {
            
        this.deposit{value: msg.value}(5); 
    }
    //buyer approve
    function testBuyerMediatorApprovalPath_buyerApprove() public {          
        this.approveRelease(5);
    }
    //mediator approve
    /// #sender: account-2
    function testBuyerMediatorApprovalPath_mediatorApprove() public {
            
        approveRelease(5);
        //fund should be released
        Assert.equal(uint(getEscrowStatus(5)), uint(escrowStatus.funds_released), "Funds should be released with buyer+mediator approval");
    }


    // TEST9: invalid escrowId should fail
    /// #value: 100000000000000000
    function testInvalidEscrowIdShouldFail() public payable {
        try this.deposit(999) {
            Assert.ok(false, "Should fail with invalid escrow ID");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid escrow ID", "Should fail with correct error message");
        }
    }

    //TEST10: pending escrow cannot be approved
    function testApproveInPendingStateShouldFail() public {
        // create escrow6, initially in pending state
        uint256 escrowId6 = createEscrow(buyer, seller, mediator);
        
        //should fail
        try this.approveRelease(escrowId6) {
            Assert.ok(false, "Should not approve in pending state");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Escrow not in deposited state", "Should fail with correct error message");
        }
    }

    //TEST11: test get escorw info
    function testGetEscrowInfo() public {
        (address _buyer, address _seller, address _mediator, uint256 _deposit, escrowStatus _status, bool _buyerApproved, bool _sellerApproved, bool _mediatorApproved) = getEscrowInfo(1);
        
        Assert.equal(_buyer, buyer, "Buyer address should match");
        Assert.equal(_seller, seller, "Seller address should match");
        Assert.equal(_mediator, mediator, "Mediator address should match");
        Assert.equal(_deposit, 0, "Deposit amount should be 0 ether");
        Assert.equal(uint(_status), uint(escrowStatus.funds_released), "Status should be funds_released");
    }

    //TEST12: test duplicate approve should fail
    function testDuplicateApprovalShouldFail_create() public {
        //create escrow7
        uint256 escrowId7 = createEscrow(buyer, seller, mediator);
    }
    //deposit
    /// #value: 500000000000000000
    function testDuplicateApprovalShouldFail_deposit() public payable {
        this.deposit{value: msg.value}(7);
    }
    //duplicate approve
    function testDuplicateApprovalShouldFail_approve1() public{
        //first time
        this.approveRelease(7);
        
        //second time--should fail
        try this.approveRelease(7) {
            Assert.ok(false, "Duplicate approval should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Already approved or invalid sender", "Should fail with correct error message");
        }
    }

    receive() external payable {}
}