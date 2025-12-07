// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../q3/Manager.sol";
import "../q3/Proposal.sol";
import "../q3/Treasury.sol";

contract ManagerTest {

    address deployer;
    address recipient;
    address emptyAddr = address(0);


    Manager manager;

    function beforeAll() public {
        deployer = TestsAccounts.getAccount(0);
        recipient = TestsAccounts.getAccount(1);
        manager = new Manager();
    }


    function testConstructorInit() public {

        Assert.equal(manager.tokenBalance(deployer), 1000, "Deployer should have 1000 tokens");

        Assert.equal(manager.totalTokenSupply(), 1000, "Total supply should be 1000");
    }


    function testProposeTransfer() public {
        uint256 amount = 500;
        string memory desc = "Transfer 500 to recipient";

        uint256 proposalId = manager.proposeTransfer(recipient, amount, desc);
        

        Assert.equal(proposalId, 0, "First proposal ID should be 0");

        Assert.equal(manager.isProposalValid(proposalId), true, "Proposal should be valid");
        

        (address proposer, address to, uint256 amt, string memory des, uint256 yes, uint256 no, bool executed) = manager.getProposal(proposalId);
        Assert.equal(proposer, deployer, "Proposer should be deployer");
        Assert.equal(to, recipient, "Recipient should be acc1");
        Assert.equal(amt, amount, "Proposal amount should be 500");
        Assert.equal(executed, false, "Proposal should not be executed");
    }


    function testProposeInvalidRecipient() public {
        bool failed = false;
        try manager.proposeTransfer(emptyAddr, 500, "Invalid proposal") {
            failed = false;
        } catch Error(string memory) {
            failed = true;
        }
        Assert.ok(failed, "Proposal with zero recipient should revert");
    }

    function testVoteAndAutoExecute() public {

        uint256 proposalId = manager.proposeTransfer(recipient, 500, "Auto execute proposal");
        

        manager.vote(proposalId, true);
        

        (,, , , uint256 yesVotes, , bool executed) = manager.getProposal(proposalId);
        Assert.equal(yesVotes, 1000, "Yes votes should be 1000");

        Assert.equal(executed, true, "Proposal should be auto-executed");
    }


    function testDuplicateVote() public {

        uint256 proposalId = manager.proposeTransfer(recipient, 100, "Duplicate vote test");

        manager.vote(proposalId, true);
        

        bool failed = false;
        try manager.vote(proposalId, true) {
            failed = false;
        } catch Error(string memory) {
            failed = true;
        }
        Assert.ok(failed, "Duplicate vote should revert");
    }
}