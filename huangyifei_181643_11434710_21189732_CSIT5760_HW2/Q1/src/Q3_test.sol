// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol"; // this import is automatically injected by Remix.
import "./Q3.sol";

contract TreasuryManagementRemixTest {
    TreasuryManagement tm;
    address owner;

    function beforeEach() public {
        tm = new TreasuryManagement();
        owner = address(this);
    }

    /// @notice Test initial token distribution
    function testInitialTokenSupply() public {
        Assert.equal(tm.balanceOf(owner), 1000000, "Owner should get 1,000,000 tokens");
        Assert.equal(tm.totalSupply(), 1000000, "Total supply should be 1,000,000 tokens");
        Assert.equal(tm.totalFunds(), 0, "Contract funds should be zero at deployment");
    }

    /// @notice Fund the treasury contract
    function testFunding() public payable {
        tm.fund{value: 1 ether}();
        Assert.equal(address(tm).balance, 1 ether, "Treasury contract should have 1 ether after funding");
        Assert.equal(tm.totalFunds(), 1 ether, "totalFunds should match balance");
    }

    /// @notice Funding zero ether should revert
    function testZeroFundingRevert() public {
        try tm.fund() {
            Assert.ok(false,"Zero funding should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid funding amount", "Reason should be 'Invalid funding amount'");
        }
    }

    /// @notice Test token transfer function
    function testTransferTokens() public {
        tm.transferTokens(address(0x123), 4321);
        Assert.equal(tm.balanceOf(owner), 1000000-4321, "Transfer decreases sender's balance");
        Assert.equal(tm.balanceOf(address(0x123)), 4321, "Recipient gets transferred tokens");
    }

    /// @notice Token transfer to zero address should fail
    function testTransferTokensZeroAddr() public {
        try tm.transferTokens(address(0), 1) {
            Assert.ok(false,"Transfer to zero address should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, to address = 0.", "Should revert with correct reason");
        }
    }

    /// @notice Token transfer more than owned should fail
    function testTransferTokensInsufficientBalance() public {
        try tm.transferTokens(address(0x123), 1000001) {
            Assert.ok(false,"Transfer more than balance should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Insufficient balance", "Should revert with correct reason");
        }
    }

    /// @notice Create a proposal after depositing ETH
    function testProposeTransfer() public {
        tm.fund{value: 5 ether}();
        tm.proposeTransfer(payable(address(0x456)), 2 ether, "Expense for something");
        TreasuryManagement.Proposal memory p = tm.getProposal(0);
        Assert.equal(p.proposer, owner, "Owner creates proposal");
        Assert.equal(uint(p.amount), 2 ether, "Proposal amount correct");
        Assert.equal(p.executed, false, "Proposal should not be executed on creation");
    }

    /// @notice Propose with empty description should fail
    function testProposeTransferEmptyDesc() public {
        tm.fund{value: 1 ether}();
        try tm.proposeTransfer(payable(address(0x456)), 1 ether, "") {
            Assert.ok(false,"Propose with empty desc should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, empty description.", "Should revert with correct reason");
        }
    }

    /// @notice Propose transfer with insufficient ETH should fail
    function testProposeTransferInsufficientEth() public {
        try tm.proposeTransfer(payable(address(0x456)), 1 ether, "desc") {
            Assert.ok(false,"Insufficient ETH should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Insufficient ETH funds", "Revert text should match");
        }
    }

    /// @notice Propose to zero address should fail
    function testProposeTransferToZeroAddr() public {
        tm.fund{value: 1 ether}();
        try tm.proposeTransfer(payable(address(0)), 1 ether, "desc") {
            Assert.ok(false,"Zero address proposal should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid, to address = 0.", "Should revert with correct reason");
        }
    }

    /// @notice Double vote should revert
    function testDoubleVoteRevert() public {
        tm.fund{value: 2 ether}();
        tm.proposeTransfer(payable(address(0x789)), 1 ether, "Voting case");
        tm.vote(0, true);
        try tm.vote(0, true) {
            Assert.ok(false,"Double vote should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Already voted", "Should revert with correct reason");
        }
    }

    /// @notice Invalid proposal id vote should revert
    function testInvalidProposalIdVote() public {
        try tm.vote(6, false) {
            Assert.ok(false,"Invalid proposal id vote should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid proposal id. Out of range.", "Should revert with correct reason");
        }
    }

    /// @notice Get proposal which exists
    function testGetProposalExists() public {
        tm.fund{value: 1 ether}();
        tm.proposeTransfer(payable(address(0x111)), 1 ether, "TestProposal");
        TreasuryManagement.Proposal memory p = tm.getProposal(0);
        Assert.equal(p.description, "TestProposal", "Description should match expectation");
    }

    /// @notice Get proposal out of range
    function testGetProposalOutOfRange() public {
        try tm.getProposal(7) {
            Assert.ok(false,"Out of range proposal should revert");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Invalid proposal id. Out of range.", "Should revert with correct reason");
        }
    }

    /// @notice Voting and automatic execution (single account vote, over 50%)
    function testVoteAndExecuteSingleHolder() public {
        tm.fund{value: 2 ether}();
        tm.proposeTransfer(payable(address(0x222)), 1 ether, "ExecuteTest");
        tm.vote(0, true); // owner is only holder, owns 1,000,000 > 50% balance
        TreasuryManagement.Proposal memory p = tm.getProposal(0);
        Assert.equal(p.executed, true, "Proposal should be executed when yesVotes > 50% of supply");
    }
}