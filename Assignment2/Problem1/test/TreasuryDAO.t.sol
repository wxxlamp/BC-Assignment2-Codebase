// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import {TreasuryDAO} from "../contracts/TreasuryDAO.sol";

contract TreasuryDAOTest is Test {
    TreasuryDAO dao;

    address member1   = address(0xA11CE);
    address member2   = address(0xB0B);
    address recipient = address(0xC0DE);

    function setUp() public {
        dao = new TreasuryDAO();
        // fund treasury so execution can transfer ETH
        vm.deal(address(dao), 2 ether);
    }

    function testAdminHasVotingPower() public {
        // basic sanity: admin has some voting power
        assertGt(dao.votingPower(address(this)), 0);
    }

    function testAssignProposeVoteExecute() public {
        // give voting power to members (API from your spec)
        dao.assignVotingPower(member1, 10);
        dao.assignVotingPower(member2, 5);

        // admin proposes a transfer
        uint256 id = dao.proposeTransfer(recipient, 0.2 ether, "Ops budget");

        // yes from admin (assumed >50% of total)
        dao.vote(id, true);

        // member2 votes (and double-vote should revert)
        vm.prank(member2);
        dao.vote(id, false);
        vm.prank(member2);
        vm.expectRevert();
        dao.vote(id, false);

        // execute and check recipient got paid
        uint256 before = recipient.balance;
        dao.executeTransfer(id);
        assertEq(recipient.balance, before + 0.2 ether);

        // proposal should be marked executed
        (, , , , , bool executed, ) = dao.getProposal(id);
        assertTrue(executed, "executed flag set");
    }

    function testNotEnoughYesVotesReverts() public {
    // give member2 small voting power so their vote is valid
    dao.assignVotingPower(member2, 1);

    uint256 id = dao.proposeTransfer(member2, 0.1 ether, "Small");
    vm.prank(member2);
    dao.vote(id, true); // yes votes exist but are below 50%

    vm.expectRevert();
    dao.executeTransfer(id);
    }


    function testInsufficientTreasuryReverts() public {
        uint256 id = dao.proposeTransfer(recipient, 10 ether, "Too big");
        dao.vote(id, true);
        vm.expectRevert();
        dao.executeTransfer(id);
    }
}
