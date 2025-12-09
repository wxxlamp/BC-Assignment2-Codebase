// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


import "remix_tests.sol";
import "remix_accounts.sol";
import "../q4/Sig.sol";


contract SigTest {

    address buyer;
    address seller;
    address mediator;
    address unauthorized;


    Sig sig;


    function beforeAll() public {

        buyer = TestsAccounts.getAccount(0);
        seller = TestsAccounts.getAccount(1);
        mediator = TestsAccounts.getAccount(2);
        unauthorized = TestsAccounts.getAccount(3);


        sig = new Sig(buyer, seller, mediator);
    }

    function testConstructorInit() public {
        Assert.equal(sig.buyer(), buyer, "Buyer should be acc0");
        Assert.equal(sig.seller(), seller, "Seller should be acc1");
        Assert.equal(sig.mediator(), mediator, "Mediator should be acc2");
    }

    /// #sender: account-0  
    function testDeposit() public {
        
        uint256 depositAmt = 1 ether;


        sig.deposit{value: depositAmt}();


        Assert.equal(sig.depositAmount(), depositAmt, "Deposit amount should be 1 ether");
        bool failed = false;
        try sig.deposit{value: 1 ether}() {
            failed = false;
        } catch Error(string memory) {
            failed = true;
        }
        Assert.ok(failed, "Duplicate deposit should revert");
    }


    /// #sender: account-3 
    function testUnauthorizedDeposit() public {
        bool failed = false;
        try sig.deposit{value: 1 ether}() {
            failed = false;
        } catch Error(string memory) {
            failed = true;
        }
        Assert.ok(failed, "Unauthorized user cannot deposit");
    }

}