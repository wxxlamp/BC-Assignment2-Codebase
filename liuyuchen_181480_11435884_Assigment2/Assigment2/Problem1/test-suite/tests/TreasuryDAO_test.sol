// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "contracts/Q3/TreasuryDAO.sol";

contract TreasuryDAOTest {

    TreasuryDAO dao;
    address testContract;

    // storage arrays used to pass to constructor
    address[] members;
    uint256[] power;

    /// Runs before each test
    function beforeEach() public {
        // clear arrays because Remix keeps state between tests
        delete members;
        delete power;

        testContract = address(this);

        // make this test contract a DAO member with full power
        members.push(testContract);
        power.push(100);

        // ⚠ do NOT send value here; test contract has 0 balance in Remix UT
        dao = new TreasuryDAO(members, power);
    }

    /// --------------------------------------------------------
    /// Constructor Tests
    /// --------------------------------------------------------
    function testConstructor() public {
        Assert.equal(dao.admin(), testContract, "Admin should be test contract");
        Assert.equal(dao.votingPower(testContract), 100, "Voting power incorrect");
        Assert.equal(dao.totalVotingPower(), 100, "Total voting power incorrect");
    }

    /// --------------------------------------------------------
    /// proposeTransfer Tests
    /// --------------------------------------------------------
    function testProposeTransfer() public {
        dao.proposeTransfer(address(0x1234), 1 ether, "Test Proposal");

        (
            address to,
            uint256 amount,
            string memory description,
            ,
            ,
            bool executed
        ) = dao.getProposal(0);

        Assert.equal(to, address(0x1234), "Recipient mismatch");
        Assert.equal(amount, 1 ether, "Amount mismatch");
        Assert.equal(description, "Test Proposal", "Description mismatch");
        Assert.equal(executed, false, "Proposal should not be executed yet");
    }

    /// --------------------------------------------------------
    /// vote Tests
    /// --------------------------------------------------------
    function testVote() public {
        dao.proposeTransfer(address(0x1234), 1 ether, "Vote Test");

        dao.vote(0, true); // yes vote with full voting power (100)

        (
            ,
            ,
            ,
            uint256 yesVotes,
            uint256 noVotes,
            /* executed */
        ) = dao.getProposal(0);

        Assert.equal(yesVotes, 100, "Yes votes should be 100");
        Assert.equal(noVotes, 0, "No votes should be 0");
    }

    /// --------------------------------------------------------
    /// executeTransfer Tests (failure path: insufficient funds)
    /// --------------------------------------------------------
    function testExecuteTransferRevertsWhenNoFunds() public {
        dao.proposeTransfer(address(0x1234), 1 ether, "Execute Test");
        dao.vote(0, true); // yesVotes = 100 (> totalVotingPower/2)

        // DAO has 0 balance, so executeTransfer should revert
        (bool success, ) =
            address(dao).call(abi.encodeWithSignature("executeTransfer(uint256)", 0));

        Assert.ok(!success, "executeTransfer should revert due to insufficient funds");
    }

    /// --------------------------------------------------------
    /// getProposal Tests (after some updates)
    /// --------------------------------------------------------
    function testGetProposalAfterVote() public {
        dao.proposeTransfer(address(0x9999), 2 ether, "Another Proposal");
        dao.vote(0, false); // vote no

        (
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        ) = dao.getProposal(0);

        Assert.equal(to, address(0x9999), "Recipient mismatch");
        Assert.equal(amount, 2 ether, "Amount mismatch");
        Assert.equal(description, "Another Proposal", "Description mismatch");
        Assert.equal(yesVotes, 0, "Yes votes should be 0");
        Assert.equal(noVotes, 100, "No votes should be 100");
        Assert.equal(executed, false, "Proposal should not be executed");
    }
}
