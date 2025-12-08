// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "@forge-std/Test.sol";
import {TreasuryManagement} from "./TreasuryManagement.sol";

/**
 * @title TreasuryManagementTest
 * @dev Test suite for the TreasuryManagement contract
 * Tests all core functionality including proposal creation, voting, and execution
 */
contract TreasuryManagementTest is Test {
    TreasuryManagement public treasury;
    address public owner;
    address public member1;
    address public member2;
    address public recipient;

    event ProposalCreated(uint256 indexed proposalId, address indexed to, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event ProposalExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    event VotingPowerGranted(address indexed member, uint256 amount);
    event TreasuryFunded(address indexed funder, uint256 amount);

    function setUp() public {
        owner = address(this);
        member1 = makeAddr("member1");
        member2 = makeAddr("member2");
        recipient = makeAddr("recipient");

        treasury = new TreasuryManagement{value: 100 wei}();
    }

    function test_Constructor() public view {
        assertEq(treasury.votingPower(owner), 100);
        assertEq(treasury.totalVotingPower(), 100);
        assertEq(treasury.getTreasuryBalance(), 100);
    }

    function test_ReceiveEther() public {
        vm.deal(member1, 5 ether);

        vm.expectEmit(true, false, false, true);
        emit VotingPowerGranted(member1, 1 ether);
        vm.expectEmit(true, false, false, true);
        emit TreasuryFunded(member1, 1 ether);

        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 1 ether}("");
        assertTrue(success);
        assertEq(treasury.getTreasuryBalance(), 100 + 1 ether);
        assertEq(treasury.votingPower(member1), 1 ether);
        assertEq(treasury.totalVotingPower(), 100 + 1 ether);
    }

    function test_ReceiveEther_RevertZeroAmount() public {
        vm.deal(member1, 5 ether);

        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 0}("");
        assertFalse(success);
    }

    function test_ProposeTransfer() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.expectEmit(true, true, false, true);
        emit ProposalCreated(0, recipient, 1 ether, "Payment for services");

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment for services");

        (address to, uint256 amount, string memory description, uint256 yesVotes, uint256 noVotes, bool executed) =
            treasury.getProposal(0);

        assertEq(to, recipient);
        assertEq(amount, 1 ether);
        assertEq(description, "Payment for services");
        assertEq(yesVotes, 0);
        assertEq(noVotes, 0);
        assertFalse(executed);
    }

    function test_ProposeTransfer_RevertNoVotingPower() public {
        vm.prank(member1);
        vm.expectRevert("No voting power");
        treasury.proposeTransfer(recipient, 1 ether, "Payment");
    }

    function test_ProposeTransfer_RevertInvalidRecipient() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        vm.expectRevert("Invalid recipient");
        treasury.proposeTransfer(address(0), 1 ether, "Payment");
    }

    function test_ProposeTransfer_RevertZeroAmount() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        vm.expectRevert("Amount must be greater than 0");
        treasury.proposeTransfer(recipient, 0, "Payment");
    }

    function test_Vote_Support() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        vm.expectEmit(true, true, false, true);
        emit Voted(0, owner, true, 100);

        treasury.vote(0, true);

        (,,, uint256 yesVotes, uint256 noVotes,) = treasury.getProposal(0);
        assertEq(yesVotes, 100);
        assertEq(noVotes, 0);
    }

    function test_Vote_Against() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        vm.expectEmit(true, true, false, true);
        emit Voted(0, owner, false, 100);

        treasury.vote(0, false);

        (,,, uint256 yesVotes, uint256 noVotes,) = treasury.getProposal(0);
        assertEq(yesVotes, 0);
        assertEq(noVotes, 100);
    }

    function test_Vote_RevertInvalidProposal() public {
        vm.expectRevert("Invalid proposal");
        treasury.vote(999, true);
    }

    function test_Vote_RevertNoVotingPower() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        vm.prank(member2);
        vm.expectRevert("No voting power");
        treasury.vote(0, true);
    }

    function test_Vote_RevertAlreadyVoted() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        treasury.vote(0, true);

        vm.expectRevert("Already voted");
        treasury.vote(0, true);
    }

    function test_ExecuteTransfer_Success() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        // Fund treasury with more ether for the transfer
        vm.deal(address(treasury), address(treasury).balance + 10 ether);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        // Vote with majority
        treasury.vote(0, true); // 100 votes

        uint256 recipientBalanceBefore = recipient.balance;
        uint256 treasuryBalanceBefore = treasury.getTreasuryBalance();

        vm.expectEmit(true, true, false, true);
        emit ProposalExecuted(0, recipient, 1 ether);

        treasury.executeTransfer(0);

        assertEq(recipient.balance, recipientBalanceBefore + 1 ether);
        assertEq(treasury.getTreasuryBalance(), treasuryBalanceBefore - 1 ether);

        (,,,,, bool executed) = treasury.getProposal(0);
        assertTrue(executed);
    }

    function test_ExecuteTransfer_RevertInvalidProposal() public {
        vm.expectRevert("Invalid proposal");
        treasury.executeTransfer(999);
    }

    function test_ExecuteTransfer_RevertAlreadyExecuted() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        // Fund treasury with more ether for the transfer
        vm.deal(address(treasury), address(treasury).balance + 10 ether);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        treasury.vote(0, true);
        treasury.executeTransfer(0);

        vm.expectRevert("Proposal already executed");
        treasury.executeTransfer(0);
    }

    function test_ExecuteTransfer_RevertInsufficientVotes() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 100 wei}("");
        assertTrue(success);

        vm.deal(member2, 5 ether);
        vm.prank(member2);
        (success,) = address(treasury).call{value: 100 wei}("");
        assertTrue(success);

        // Fund treasury with more ether for the transfer
        vm.deal(address(treasury), address(treasury).balance + 10 ether);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        // Vote with minority (100 out of 300 total)
        treasury.vote(0, true);

        vm.expectRevert("Insufficient votes");
        treasury.executeTransfer(0);
    }

    function test_ExecuteTransfer_RevertInsufficientBalance() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 20 ether, "Payment");

        treasury.vote(0, true);

        vm.expectRevert("Insufficient treasury balance");
        treasury.executeTransfer(0);
    }

    function test_Vote_AfterExecution() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        // Fund treasury with more ether for the transfer
        vm.deal(address(treasury), address(treasury).balance + 10 ether);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        treasury.vote(0, true);
        treasury.executeTransfer(0);

        vm.prank(member1);
        vm.expectRevert("Proposal already executed");
        treasury.vote(0, true);
    }

    function test_MultipleProposals() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.deal(member2, 5 ether);
        vm.prank(member2);
        (success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment 1");

        vm.prank(member2);
        treasury.proposeTransfer(recipient, 2 ether, "Payment 2");

        assertEq(treasury.proposalCount(), 2);

        (address to1, uint256 amount1,,,,) = treasury.getProposal(0);
        (address to2, uint256 amount2,,,,) = treasury.getProposal(1);

        assertEq(to1, recipient);
        assertEq(amount1, 1 ether);
        assertEq(to2, recipient);
        assertEq(amount2, 2 ether);
    }

    function test_HasVoted() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 50 wei}("");
        assertTrue(success);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        assertFalse(treasury.hasVoted(0, owner));
        assertFalse(treasury.hasVoted(0, member1));

        treasury.vote(0, true);

        assertTrue(treasury.hasVoted(0, owner));
        assertFalse(treasury.hasVoted(0, member1));
    }

    function test_ComplexVotingScenario() public {
        vm.deal(member1, 5 ether);
        vm.prank(member1);
        (bool success,) = address(treasury).call{value: 30 wei}("");
        assertTrue(success);

        vm.deal(member2, 5 ether);
        vm.prank(member2);
        (success,) = address(treasury).call{value: 20 wei}("");
        assertTrue(success);
        // Total voting power: 150 (100 + 30 + 20)

        // Fund treasury with more ether for the transfer
        vm.deal(address(treasury), address(treasury).balance + 10 ether);

        vm.prank(member1);
        treasury.proposeTransfer(recipient, 1 ether, "Payment");

        // Vote: owner (100) yes, member2 (20) no
        treasury.vote(0, true);
        vm.prank(member2);
        treasury.vote(0, false);

        (,,, uint256 yesVotes, uint256 noVotes,) = treasury.getProposal(0);
        assertEq(yesVotes, 100);
        assertEq(noVotes, 20);

        // 100 > 75 (50% of 150), should execute
        treasury.executeTransfer(0);

        (,,,,, bool executed) = treasury.getProposal(0);
        assertTrue(executed);
    }

    function test_GetProposal_RevertInvalidProposal() public {
        vm.expectRevert("Invalid proposal");
        treasury.getProposal(999);
    }

    function test_HasVoted_RevertInvalidProposal() public {
        vm.expectRevert("Invalid proposal");
        treasury.hasVoted(999, owner);
    }
}
