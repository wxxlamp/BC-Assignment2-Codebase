// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "./que3.sol";

contract TreasuryManagementTest is Test {
    TreasuryManagement gov;
    address user1 = address(0xA11);
    address user2 = address(0xB22);

    function setUp() public {
        gov = new TreasuryManagement();

        // Mint tokens to users
        vm.startPrank(gov.deployer());
        gov.transfer(user1, 20);
        gov.transfer(user2, 30);
        vm.stopPrank();

        // Deposit tokens to treasury
        vm.startPrank(user1);
        gov.approve(address(gov), 5);
        gov.deposit(5);
        vm.stopPrank();
    }

    function testCreateProposal() public {
        vm.prank(user1);
        gov.proposeTransfer(user2, 3, "Transfer test");

        (
            address proposer,
            address to,
            uint256 amount,
            ,
            ,
            ,
            bool executed
        ) = gov.getProposal(0);

        assertEq(proposer, user1);
        assertEq(to, user2);
        assertEq(amount, 3);
        assertTrue(executed == false);
    }

    function testVoteYes() public {
        vm.prank(user1);
        gov.proposeTransfer(user2, 3, "Transfer test");

        vm.prank(user2);
        gov.vote(0, true);

        (, , , , uint256 yesVotes, , ) = gov.getProposal(0);

        assertEq(yesVotes, 30 * gov.perTokenPower());
    }

    function testCannotDoubleVote() public {
        vm.prank(user1);
        gov.proposeTransfer(user2, 3, "Transfer");

        vm.startPrank(user2);
        gov.vote(0, true);
        vm.expectRevert("Already voted");
        gov.vote(0, true);
        vm.stopPrank();
    }

    function testExecuteProposal() public {
        vm.prank(user1);
        gov.proposeTransfer(user2, 3, "Transfer 3 tokens");

        // Yes vote from user2 (30 tokens)
        vm.prank(user2);
        gov.vote(0, true);

        vm.prank(user1);
        gov.executeTransfer(0);

        assertEq(gov.balanceOf(user2), 30 + 3);
    }

    function testExecuteFailsWithoutMajority() public {
        vm.prank(user1);
        gov.proposeTransfer(user2, 3, "Transfer");

        vm.prank(user1); // 20 tokens only
        gov.vote(0, true);

        vm.prank(user2);
        vm.expectRevert("Majority not reached");
        gov.executeTransfer(0);
    }

    function testFuzzVoting(uint128 amount) public {
        vm.assume(amount > 0 && amount < 50);

        vm.prank(user1);
        gov.proposeTransfer(user2, amount, "Fuzz");

        vm.prank(user2);
        gov.vote(0, true);

        (, , uint256 propAmount, , , , ) = gov.getProposal(0);
        assertEq(propAmount, amount);
    }
}
