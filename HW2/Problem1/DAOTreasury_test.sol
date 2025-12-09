// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/DAOTreasury.sol";

contract DAOTreasuryTest {
    DAOTreasury dao;

    address admin;
    address member1;
    address member2;
    address recipient;

    function beforeAll() public {
        admin = address(this);
        member1 = address(0x1);
        member2 = address(0x2);
        recipient = address(0x3);
    }

    function beforeEach() public {
        dao = new DAOTreasury(); // admin = address(this), initial votingPower = 1000
    }

    function testInitialVotingPowerAndAdmin() public {
        Assert.equal(dao.admin(), admin, "Admin mismatch");

        uint256 powerAdmin = dao.votingPower(admin);
        uint256 totalPower = dao.totalVotingPower();

        Assert.equal(powerAdmin, uint256(1000), "Initial admin voting power should be 1000");
        Assert.equal(totalPower, uint256(1000), "Initial total voting power should be 1000");
    }

    function testAssignVotingPower() public {
        dao.assignVotingPower(member1, 500);

        uint256 powerMember1 = dao.votingPower(member1);
        uint256 totalPower = dao.totalVotingPower();

        Assert.equal(powerMember1, uint256(500), "member1 voting power mismatch");
        Assert.equal(totalPower, uint256(1500), "totalVotingPower mismatch after assignment");
    }

    function testDepositZeroEthReverts() public {
        // direct low-level call with 0 value, should hit require(msg.value > 0)
        (bool success, ) = address(dao).call(
            abi.encodeWithSignature("deposit()")
        );
        Assert.ok(!success, "deposit with 0 ETH should fail");
    }

    function testCreateProposalAndViewIt() public {
        uint256 proposalId = dao.proposeTransfer(
            recipient,
            1 ether,
            "Test payout"
        );

        (
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed,
            address proposer
        ) = dao.getProposal(proposalId);

        Assert.equal(to, recipient, "Proposal recipient mismatch");
        Assert.equal(amount, 1 ether, "Proposal amount mismatch");
        Assert.equal(description, "Test payout", "Description mismatch");
        Assert.equal(yesVotes, uint256(0), "yesVotes should start at 0");
        Assert.equal(noVotes, uint256(0), "noVotes should start at 0");
        Assert.ok(!executed, "Proposal should not be executed yet");
        Assert.equal(proposer, admin, "Proposer mismatch");
    }

    function testVoteAndDoubleVoteReverts() public {
        uint256 proposalId = dao.proposeTransfer(
            recipient,
            1 ether,
            "Double-vote test"
        );

        // first vote as admin – should succeed
        dao.vote(proposalId, true);

        // second vote from same address should revert ("Already voted")
        (bool success, ) = address(dao).call(
            abi.encodeWithSignature("vote(uint256,bool)", proposalId, true)
        );
        Assert.ok(!success, "Second vote from same address should fail");
    }

    function testExecuteTransferFailsWithoutTreasuryFunds() public {
        // create proposal with amount > 0
        uint256 proposalId = dao.proposeTransfer(
            recipient,
            1 ether,
            "Insufficient treasury test"
        );

        // vote YES with full voting power (admin)
        dao.vote(proposalId, true);

        // yesVotes * 2 > totalVotingPower is satisfied,
        // but treasury has zero ETH so executeTransfer should revert
        (bool success, ) = address(dao).call(
            abi.encodeWithSignature("executeTransfer(uint256)", proposalId)
        );
        Assert.ok(!success, "executeTransfer should fail with insufficient treasury ETH");
    }

    function testTreasuryBalanceView() public {
        uint256 bal = dao.treasuryBalance();
        // since we never successfully deposited ETH, this should be 0
        Assert.equal(bal, uint256(0), "Treasury balance should be 0 in this test");
    }

    receive() external payable {}
}