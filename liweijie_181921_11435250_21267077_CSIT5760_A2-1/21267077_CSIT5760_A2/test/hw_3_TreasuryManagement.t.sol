// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.21; 

import {Test} from "forge-std/Test.sol";
import {Treasury} from "../src/hw_3_TreasuryManagement.sol";

contract TreasuryTest is Test {
    Treasury public treasury;
    address donor1;
    address donor2;
    address recipient;

    function setUp() public {
        donor1 = address(0x1);
        donor2 = address(0x2);
        recipient = address(0x3);

        treasury = new Treasury();
    }

    function test_DonateUpdatesBalance() public {
        vm.deal(donor1, 1 ether);
        vm.prank(donor1);
        treasury.donate{value: 0.5 ether}();

        assertEq(treasury.getDonorAmounts(donor1), 0.5 ether, "Donor1 balance mismatch");
        assertEq(treasury.getTotalDonations(), 0.5 ether, "Total donations mismatch");
        assertEq(treasury.getB(), 0.5 ether, "Treasury ETH balance mismatch");
    }

    function test_ProposeTransferIncrementsCount() public {
        treasury.proposeTransfer(recipient, 1 ether, "Test proposal");
        assertEq(treasury.getProposalCount(), 1, "Proposal count should be 1");
    }

    function test_VoteRequiresDonation() public {
        treasury.proposeTransfer(recipient, 1 ether, "Test proposal");

        vm.prank(donor1);
        vm.expectRevert("cant vote");
        treasury.vote(1, true);
    }

    function testFuzz_Donate(uint256 amount) public {
        vm.assume(amount > 0 && amount < 1 ether);
        vm.deal(donor1, amount);

        vm.prank(donor1);
        treasury.donate{value: amount}();

        assertEq(treasury.getDonorAmounts(donor1), amount, "Donor1 balance mismatch");
    }

    function test_FullGovernanceFlow() public {
        // Step 1: donor1 donates
        vm.deal(donor1, 2 ether);
        vm.prank(donor1);
        treasury.donate{value: 1 ether}();

        // Step 2: donor2 donates
        vm.deal(donor2, 2 ether);
        vm.prank(donor2);
        treasury.donate{value: 1 ether}();

        assertEq(treasury.getTotalDonations(), 2 ether, "Total donations should be 2 ether");

        // Step 3: donor1 proposes transfer
        vm.prank(donor1);
        treasury.proposeTransfer(recipient, 1 ether, "Fund recipient");

        (address proposer,, uint256 amount,, uint256 yesVotes,, bool executed) = treasury.getProposal(1);
        assertEq(proposer, donor1, "Proposer mismatch");
        assertEq(amount, 1 ether, "Proposal amount mismatch");
        assertEq(executed, false, "Proposal should not be executed yet");

        // Step 4: donor1 votes yes
        vm.prank(donor1);
        treasury.vote(1, true);

        // Step 5: donor2 votes yes
        vm.prank(donor2);
        treasury.vote(1, true);

        // Step 6: execute transfer
        uint256 beforeBalance = recipient.balance;
        vm.prank(donor1);
        treasury.executeTransfer(1);

        uint256 afterBalance = recipient.balance;
        assertEq(afterBalance - beforeBalance, 1 ether, "Recipient should receive 1 ether");

        (, , , , , , bool executedFinal) = treasury.getProposal(1);
        assertTrue(executedFinal, "Proposal should be executed");
    }
}
