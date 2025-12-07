// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/problem3.sol";

contract TreasuryTest is Test {
    Treasury internal treasury;
    address internal deployer;
    address internal recipient;
    address internal nonMember;

    function setUp() public {
        deployer = address(this);           
        recipient = address(0xBEEF);
        nonMember = address(0xCAFE);

        treasury = new Treasury();

        vm.deal(address(treasury), 10 ether);
    }

    function testConstructorAssignsVotingPowerAndTotal() public view{
        uint256 power = treasury.votingPower(deployer);
        uint256 total = treasury.totalVotingPower();
        assertEq(power, 1000, "Deployer voting power should be 1000");
        assertEq(total, 1000, "Total voting power should be 1000");
    }

    function testOnlyMemberCannotPropose() public {
        vm.prank(nonMember);

        // Fault: The revert string does not match the actual content of the contract, causing the test to fail.
        // vm.expectRevert(bytes("Only DAO members can do this"));

        // Fix 
        // in contract
        // require(votingPower[msg.sender] > 0, "Only DAO members can perform this action");
        vm.expectRevert(bytes("Only DAO members can perform this action"));

        treasury.proposeTransfer(recipient, 1 ether, "Non-member proposal");
    }

    function testProposeTransferStoresProposalAndEmitsEvent() public {
        uint256 beforeCount = treasury.proposalCount();

        vm.expectEmit(true, true, false, true);
        emit Treasury.ProposalCreated(
            beforeCount,
            deployer,
            recipient,
            1 ether,
            "Test proposal"
        );

        treasury.proposeTransfer(recipient, 1 ether, "Test proposal");

        uint256 afterCount = treasury.proposalCount();
        assertEq(afterCount, beforeCount + 1, "Proposal count should increase");

        (
            address proposer,
            address to,
            uint256 amount,
            string memory purpose,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        ) = treasury.getProposal(beforeCount);

        assertEq(proposer, deployer, "Proposer mismatch");
        assertEq(to, recipient, "Recipient mismatch");
        assertEq(amount, 1 ether, "Amount mismatch");
        assertEq(keccak256(bytes(purpose)), keccak256(bytes("Test proposal")));
        assertEq(yesVotes, 0, "Yes votes should start at 0");
        assertEq(noVotes, 0, "No votes should start at 0");
        assertEq(executed, false, "Proposal should not be executed yet");
    }

    function testProposeTransferRevertsOnZeroAmount() public {
        vm.expectRevert(bytes("Amount must be greater than zero"));
        treasury.proposeTransfer(recipient, 0, "Zero amount");
    }

    function testProposeTransferRevertsOnZeroAddress() public {
        vm.expectRevert(bytes("Invalid recipient address"));
        treasury.proposeTransfer(address(0), 1 ether, "Zero address");
    }

    function testVoteYesIncreasesYesVotesAndMarksHasVoted() public {
        treasury.proposeTransfer(recipient, 1 ether, "Voting test");
        uint256 proposalId = 0;

        vm.expectEmit(true, true, false, true);
        emit Treasury.VoteCast(proposalId, deployer, true, 1000);

        treasury.vote(proposalId, true);

        (
            ,
            ,
            ,
            ,
            uint256 yesVotes,
            uint256 noVotes,

        ) = treasury.getProposal(proposalId);

        assertEq(yesVotes, 1000, "Yes votes should equal deployer power");
        assertEq(noVotes, 0, "No votes should still be 0");
        assertTrue(treasury.hasVoted(proposalId, deployer), "Voter should be marked as hasVoted");
    }

    function testCannotDoubleVote() public {
        treasury.proposeTransfer(recipient, 1 ether, "Double vote");
        uint256 proposalId = 0;

        treasury.vote(proposalId, true);

        vm.expectRevert(bytes("Already voted"));
        treasury.vote(proposalId, false);
    }

    function testVoteRevertsOnInvalidProposalId() public {
        vm.expectRevert(bytes("Invalid proposal id"));
        treasury.vote(999, true);
    }

    function testExecuteTransferRevertsIfNotPassedThreshold() public {
        treasury.proposeTransfer(recipient, 1 ether, "Threshold not met");
        uint256 proposalId = 0;

        vm.expectRevert(bytes("Proposal did not pass"));
        treasury.executeTransfer(proposalId);
    }

    function testExecuteTransferRevertsWhenInsufficientFunds() public {
        treasury.proposeTransfer(recipient, 100 ether, "Too big");
        uint256 proposalId = 0;

        treasury.vote(proposalId, true);

        vm.expectRevert(bytes("Treasury has insufficient funds"));
        treasury.executeTransfer(proposalId);
    }

    function testExecuteTransferSucceedsAndTransfersEth() public {
        uint256 startTreasuryBalance = address(treasury).balance;
        uint256 startRecipientBalance = recipient.balance;

        treasury.proposeTransfer(recipient, 1 ether, "Payout");
        uint256 proposalId = 0;

        treasury.vote(proposalId, true);

        vm.expectEmit(true, true, false, true);
        emit Treasury.ProposalExecuted(proposalId, recipient, 1 ether);

        treasury.executeTransfer(proposalId);

        (
            ,
            address to,
            uint256 amount,
            ,
            ,
            ,
            bool executed
        ) = treasury.getProposal(proposalId);

        assertTrue(executed, "Proposal should be executed");
        assertEq(to, recipient, "Executed to wrong recipient");
        assertEq(amount, 1 ether, "Executed with wrong amount");

        uint256 endTreasuryBalance = address(treasury).balance;
        uint256 endRecipientBalance = recipient.balance;

        assertEq(
            startTreasuryBalance - endTreasuryBalance,
            1 ether,
            "Treasury should decrease by 1 ether"
        );
        assertEq(
            endRecipientBalance - startRecipientBalance,
            1 ether,
            "Recipient should receive 1 ether"
        );

        vm.expectRevert(bytes("Proposal already executed"));
        treasury.executeTransfer(proposalId);
    }

    function testExecuteTransferRevertsOnInvalidProposalId() public {
        vm.expectRevert(bytes("Invalid proposal id"));
        treasury.executeTransfer(42);
    }

    function testGetProposalRevertsOnNonexistentProposal() public {
        vm.expectRevert(bytes("DAOTreasury: Proposal does not exist"));
        treasury.getProposal(0);
    }
}
