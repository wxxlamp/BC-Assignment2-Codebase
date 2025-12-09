// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/problem3.sol"; 

contract DecentralizedTreasuryManagementTest is Test {

    DecentralizedTreasuryManagement public dao;

    address admin = address(1);
    address member1 = address(2);
    address member2 = address(3);
    address nonMember = address(4);
    address receiver = address(5);

    uint256 constant INITIAL_SUPPLY = 1_000_000 * 1e18;

    function setUp() public {
        vm.prank(admin);
        dao = new DecentralizedTreasuryManagement();

        // 
        vm.prank(admin);
        dao.transfer(member1, 400_000 * 1e18);

        vm.prank(admin);
        dao.transfer(member2, 300_000 * 1e18);

        // 
        vm.deal(address(dao), 10 ether);
    }

    // ------------------------------------------------
    // 1. Deployment
    // ------------------------------------------------

    function test_InitialSupplyMinted() public view {
        assertEq(dao.totalSupply(), INITIAL_SUPPLY);
        assertEq(dao.balanceOf(admin), 300_000 * 1e18); 
        assertEq(dao.balanceOf(member1), 400_000 * 1e18);
        assertEq(dao.balanceOf(member2), 300_000 * 1e18);
    }

    // ------------------------------------------------
    // 2. Propose
    // ------------------------------------------------

    function test_MemberCanCreateProposal() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(
            receiver,
            1 ether,
            "Pay supplier"
        );

        assertEq(id, 0);

        (
            address proposer,
            address to,
            uint256 amount,
            ,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        ) = dao.getProposal(id);

        assertEq(proposer, member1);
        assertEq(to, receiver);
        assertEq(amount, 1 ether);
        assertEq(yesVotes, 0);
        assertEq(noVotes, 0);
        assertFalse(executed);
    }

    function test_NonMemberCannotPropose() public {
        vm.prank(nonMember);
        vm.expectRevert("Not a token holder");
        dao.proposeTransfer(receiver, 1 ether, "invalid");
    }

    function test_RevertIfZeroAddress() public {
        vm.prank(member1);
        vm.expectRevert("Invalid recipient");
        dao.proposeTransfer(address(0), 1 ether, "invalid");
    }

    function test_RevertIfZeroAmount() public {
        vm.prank(member1);
        vm.expectRevert("Amount must be greater than zero");
        dao.proposeTransfer(receiver, 0, "invalid");
    }

    // ------------------------------------------------
    // 3. Voting
    // ------------------------------------------------

    function test_UserCanVoteYes() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 1 ether, "payment");

        vm.prank(member1);
        dao.vote(id, true);

        (, , , , uint256 yesVotes, uint256 noVotes, ) = dao.getProposal(id);

        assertEq(yesVotes, dao.balanceOf(member1));
        assertEq(noVotes, 0);
    }

    function test_UserCanVoteNo() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 1 ether, "payment");

        vm.prank(member2);
        dao.vote(id, false);

        (, , , , uint256 yesVotes, uint256 noVotes, ) = dao.getProposal(id);

        assertEq(yesVotes, 0);
        assertEq(noVotes, dao.balanceOf(member2));
    }

    function test_RevertIfDoubleVote() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 1 ether, "payment");

        vm.prank(member1);
        dao.vote(id, true);

        vm.prank(member1);
        vm.expectRevert("Already voted");
        dao.vote(id, true);
    }

    function test_NonMemberCannotVote() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 1 ether, "payment");

        vm.prank(nonMember);
        vm.expectRevert("Not a token holder");
        dao.vote(id, true);
    }

    // ------------------------------------------------
    // 4. Execute
    // ------------------------------------------------

    function test_CanExecuteIfMajority() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 2 ether, "approved");

        // member1 + member2 => 70%
        vm.prank(member1);
        dao.vote(id, true);

        vm.prank(member2);
        dao.vote(id, true);

        uint256 balanceBefore = receiver.balance;

        dao.executeTransfer(id);

        uint256 balanceAfter = receiver.balance;

        assertEq(balanceAfter - balanceBefore, 2 ether);

        (, , , , , , bool executed) = dao.getProposal(id);
        assertTrue(executed);
    }

    function test_RevertIfNotEnoughVotes() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 2 ether, "fail");

        // 
        vm.prank(member1);
        dao.vote(id, true);

        vm.expectRevert("Not enough yes votes");
        dao.executeTransfer(id);
    }

    function test_RevertIfTreasuryHasNoFunds() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 20 ether, "fail");

        vm.prank(member1);
        dao.vote(id, true);

        vm.prank(member2);
        dao.vote(id, true);

        vm.expectRevert("Insufficient treasury funds");
        dao.executeTransfer(id);
    }

    function test_RevertIfAlreadyExecuted() public {
        vm.prank(member1);
        uint256 id = dao.proposeTransfer(receiver, 1 ether, "once");

        vm.prank(member1);
        dao.vote(id, true);

        vm.prank(member2);
        dao.vote(id, true);

        dao.executeTransfer(id);

        vm.expectRevert("Proposal already executed");
        dao.executeTransfer(id);
    }

    // ------------------------------------------------
    // 5. Helpers
    // ------------------------------------------------

    function test_GetProposalCount() public {
        vm.prank(member1);
        dao.proposeTransfer(receiver, 1 ether, "one");

        vm.prank(member2);
        dao.proposeTransfer(receiver, 1 ether, "two");

        assertEq(dao.getProposalCount(), 2);
    }
}
