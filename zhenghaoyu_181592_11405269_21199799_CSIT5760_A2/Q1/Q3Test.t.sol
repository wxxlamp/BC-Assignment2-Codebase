// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Test.sol";
import "../src/Q3.sol";

contract Q3Test is Test {
    TreasuryDAO dao;

    address admin = address(0xA1);
    address member1 = address(0xB1);
    address member2 = address(0xC1);
    address recipient = address(0xD1);

    function setUp() public {
        vm.deal(admin, 10 ether);
        vm.prank(admin);
        dao = new TreasuryDAO{value: 1 ether}();
    }

    function testAssignVotingPower() public {
        vm.prank(admin);
        dao.assignVotingPower(member1, 50);
        assertEq(dao.votingPower(member1), 50);
    }

    function testCreateProposal() public {
        vm.prank(admin);
        uint256 id = dao.proposeTransferCreate(recipient, 0.1 ether, "Transfer test");
        (address proposer,, uint256 amount,, , , bool executed) = dao.getProposal(id);
        assertEq(proposer, admin);
        assertEq(amount, 0.1 ether);
        assertEq(executed, false);
    }

    function testVoteAndExecuteTransfer() public {
        vm.prank(admin);
        dao.assignVotingPower(member1, 260);
        vm.prank(admin);
        dao.assignVotingPower(member2, 40);

        vm.prank(member1);
        uint256 id = dao.proposeTransferCreate(recipient, 0.5 ether, "DAO payout");

        assertEq(recipient.balance, 0);

        vm.prank(member1);
        dao.vote(id, true);

        assertEq(recipient.balance, 0.5 ether);

        (, , , , , , bool executed) = dao.getProposal(id);
        assertTrue(executed);
    }

    function testVoteFailsIfAlreadyVoted() public {
        vm.prank(admin);
        dao.assignVotingPower(member1, 100);

        vm.prank(member1);
        uint256 id = dao.proposeTransferCreate(recipient, 0.1 ether, "Double vote");

        vm.prank(member1);
        dao.vote(id, true);

        vm.prank(member1);
        vm.expectRevert("Already voted");
        dao.vote(id, false);
    }

    function testVoteFailsIfNoVotingPower() public {
        vm.prank(admin);
        uint256 id = dao.proposeTransferCreate(recipient, 0.1 ether, "No power vote");

        vm.prank(address(0xE1));
        vm.expectRevert("No voting power");
        dao.vote(id, true);
    }

    function testProposalFailsIfInsufficientBalance() public {
        vm.prank(admin);
        dao.assignVotingPower(member1, 200);

        vm.prank(member1);
        uint256 id = dao.proposeTransferCreate(recipient, 10 ether, "Too much");

        vm.prank(member1);
        vm.expectRevert("Insufficient balance");
        dao.vote(id, true);
    }
}
