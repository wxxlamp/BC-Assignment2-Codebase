// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/Q3_Treasury.sol";
import "../contracts/TestHelpers.sol";

contract TreasuryTest {
    Treasury treasury;
    TreasuryMember member1;
    TreasuryMember member2;

    address payable recipient = payable(address(0x123456));

    function beforeAll() public {
        treasury = new Treasury();
        member1 = new TreasuryMember();
        member2 = new TreasuryMember();

        // redistribute voting power: admin 40, member1 40, member2 20
        treasury.setVotingPower(address(member1), 40);
        treasury.setVotingPower(address(member2), 20);
        treasury.setVotingPower(address(this), 40);
    }

    function testInitialAdminAndVotingPower() public {
        Assert.equal(treasury.admin(), address(this), "Admin should be this contract");
        Assert.equal(treasury.totalVotingPower(), uint256(100), "Total voting power should be 100");

        uint256 powerAdmin = treasury.votingPower(address(this));
        uint256 power1 = treasury.votingPower(address(member1));
        uint256 power2 = treasury.votingPower(address(member2));

        Assert.equal(powerAdmin, uint256(40), "Admin power should be 40");
        Assert.equal(power1, uint256(40), "Member1 power should be 40");
        Assert.equal(power2, uint256(20), "Member2 power should be 20");
    }

    function testProposalCreationValidation() public {
        // invalid recipient
        try member1.propose(
            treasury,
            address(0),
            1 ether,
            "Invalid recipient"
        ) {
            Assert.ok(false, "Proposal with zero address should fail");
        } catch {
            // expected
        }

        // invalid amount
        try member1.propose(
            treasury,
            recipient,
            0,
            "Zero amount"
        ) {
            Assert.ok(false, "Proposal with zero amount should fail");
        } catch {
            // expected
        }
    }

    function testExecuteFailsWithoutFunds() public {
        uint256 amount = 2 ether;

        member1.propose(
            treasury,
            recipient,
            amount,
            "Pay contributor"
        );

        uint256 proposalId = 1;

        // votes from member1 and member2 -> yesVotes = 60 (> 50%)
        member1.vote(treasury, proposalId, true);
        member2.vote(treasury, proposalId, true);

        // now we have majority but NO funds in treasury -> should revert with "Insufficient funds"
        try treasury.executeTransfer(proposalId) {
            Assert.ok(false, "Execution should fail when treasury has no balance");
        } catch {
            // expected
        }
    }

    function testExecuteWithoutEnoughYesVotes() public {
        // create a new proposal but do not vote
        treasury.proposeTransfer(recipient, 1 ether, "No votes");
        uint256 id = 2;

        try treasury.executeTransfer(id) {
            Assert.ok(false, "Should fail without enough yes votes");
        } catch {
            // expected
        }
    }

    receive() external payable {}
}
