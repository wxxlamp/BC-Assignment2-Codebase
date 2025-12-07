// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/TreasuryManagement.sol";

contract TestTreasuryManagement {
    TreasuryManagement treasury;

    address gov     = TestsAccounts.getAccount(0);  // 部署者，有 1000 投票权
    address voter1  = TestsAccounts.getAccount(1);
    address voter2  = TestsAccounts.getAccount(2);
    address voter3  = TestsAccounts.getAccount(3);
    address receiver = TestsAccounts.getAccount(9);

    function beforeAll() public {
        treasury = new TreasuryManagement();

        // 使用 debug 函数给测试账户分配投票权（作业专用技巧）
        treasury.debugSetVotingPower(voter1, 4000);
        treasury.debugSetVotingPower(voter2, 4000);
        treasury.debugSetVotingPower(voter3, 3000);
    }

    /// #sender: account-0
    function testInitialState() public {
        Assert.equal(treasury.money(), 1000, "Initial money wrong");
        Assert.equal(treasury.votingPower(gov), 1000, "Deployer voting power wrong");
        Assert.equal(treasury.proposalCount(), 0, "Proposal count should be 0");
    }

    /// #sender: account-0
    function testCreateProposal() public {
        treasury.proposeTransfer(receiver, 500, "Fund marketing");
        Assert.equal(treasury.proposalCount(), 1, "Proposal not created");
        Assert.equal(treasury.proposeamount(1), 500, "Amount wrong");
        Assert.equal(treasury.totalVotingPower(1), 10000, "Threshold wrong");
    }

    /// #sender: account-1
    function testVoter1VoteYes() public {
        treasury.vote(1, true);
        Assert.equal(treasury.proposalForVotes(1), 4000, "Vote not counted");
    }

    /// #sender: account-2
    function testVoter2VoteYes() public {
        treasury.vote(1, true);
        Assert.equal(treasury.proposalForVotes(1), 8000, "Total for votes wrong");
    }

    /// #sender: account-3
    function testCannotVoteWithoutPower() public {
        try treasury.vote(1, true) {
            Assert.ok(false, "Should revert - no voting power");
        } catch Error(string memory reason) {
            Assert.equal(reason, "No voting power", "Wrong revert message");
        }
    }

    /// #sender: account-1
    function testCannotVoteTwice() public {
        try treasury.vote(1, false) {
            Assert.ok(false, "Should revert - already voted");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Already voted", "Wrong revert message");
        }
    }

    /// #sender: account-0
    function testExecuteSuccessfulProposal() public {
   
        payable(address(treasury)).call{value: 10 ether}("");

        treasury.executeTransfer(1);

        Assert.equal(treasury.ProposeExecute(1), true, "Proposal not executed");
        Assert.equal(receiver.balance, 500, "Receiver didn't get money");
        Assert.equal(treasury.money(), 1000 - 500, "Treasury money not deducted");
    }



    function integrationStep1_CreateProposal() public {
        treasury.proposeTransfer(receiver, 300, "Integration test");
    }

    function integrationStep2_Voter1Votes() public {
        treasury.vote(3, true);
    }

 
    function integrationStep3_Voter2Votes() public {
        treasury.vote(3, true);
    }


    function integrationStep4_ExecuteAndCheck() public {
        payable(address(treasury)).call{value: 10 ether}("");
        treasury.executeTransfer(3);

        Assert.equal(receiver.balance, 300, "Final payment wrong");
        Assert.equal(treasury.ProposeExecute(3), true, "Final execution status wrong");
    }
}