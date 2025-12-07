// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../Q3_Treasury.sol";
import "../TreasuryTestToken.sol";

contract TreasuryTest {
    DAOTreasury public treasury;
    TreasuryTestToken public voteToken;
    
    address owner;
    address voter1;
    address voter2;
    address recipient;
    
    uint256 constant INITIAL_SUPPLY = 1000 * 10**18;

    function beforeAll() public {
        owner = address(this);
        voter1 = address(0x111);
        voter2 = address(0x222);
        recipient = address(0x333);
        
        voteToken = new TreasuryTestToken(INITIAL_SUPPLY);
        treasury = new DAOTreasury(address(voteToken));
        
        voteToken.transfer(voter1, 400 * 10**18);
        voteToken.transfer(voter2, 300 * 10**18);
        
        // payable(address(treasury)).transfer(5 ether);
    }

    function testContractSetup() public {
        Assert.equal(treasury.owner(), owner, "Owner set correctly");
        Assert.equal(address(treasury.voteToken()), address(voteToken), "Token set correctly");
        Assert.equal(treasury.paused(), false, "Not paused initially");
    }

    function testProposalCreation() public {
        uint256 startCount = treasury.totalProposals();
        
        treasury.proposePayment(recipient, 1 ether, "Test proposal");
        
        Assert.equal(treasury.totalProposals(), startCount + 1, "Proposal count increased");
        
        (address creator, , uint256 amount, , , , , bool completed) = treasury.getProposal(1);
        Assert.equal(creator, owner, "Creator correct");
        Assert.equal(amount, 1 ether, "Amount correct");
        Assert.equal(completed, false, "Not completed");
    }

    function testInvalidProposals() public {
        // Zero address
        try treasury.proposePayment(address(0), 1 ether, "Test") {
            Assert.ok(false, "Should reject zero address");
        } catch {
            Assert.ok(true, "Zero address rejected");
        }
        
        // Zero amount
        try treasury.proposePayment(recipient, 0, "Test") {
            Assert.ok(false, "Should reject zero amount");
        } catch {
            Assert.ok(true, "Zero amount rejected");
        }
    }

    function testVotingPower() public {
        Assert.equal(treasury.getVotingPower(voter1), 400 * 10**18, "Voter1 power correct");
        Assert.equal(treasury.getVotingPower(voter2), 300 * 10**18, "Voter2 power correct");
        Assert.equal(treasury.getVotingPower(address(0x444)), 0, "Non-voter has no power");
    }

    function testPauseFunctionality() public {
        treasury.pause();
        Assert.equal(treasury.paused(), true, "Contract paused");
        
        treasury.unpause();
        Assert.equal(treasury.paused(), false, "Contract unpaused");
    }

    function testTreasuryOperations() public {
        // uint256 startBalance = treasury.treasuryBalance();
        
        treasury.proposePayment(recipient, 0.5 ether, "Status test");
        string memory status = treasury.getStatus(treasury.totalProposals());
        Assert.equal(status, "Voting in progress", "Correct status");
    }

    function testInvalidAccess() public {
        try treasury.getProposal(999) {
            Assert.ok(false, "Should reject invalid ID");
        } catch {
            Assert.ok(true, "Invalid ID rejected");
        }
    }

    function testMultipleProposals() public {
        uint256 startCount = treasury.totalProposals();
        
        treasury.proposePayment(recipient, 0.1 ether, "Proposal 1");
        treasury.proposePayment(voter1, 0.2 ether, "Proposal 2");
        
        Assert.equal(treasury.totalProposals(), startCount + 2, "Multiple proposals tracked");
    }

    function testVoteTracking() public {
        uint256 proposalId = treasury.totalProposals();
        bool hasVoted = treasury.hasVoted(proposalId, voter1);
        Assert.equal(hasVoted, false, "No votes initially");
    }

    function testWorkflowIntegration() public {
        uint256 startCount = treasury.totalProposals();
        
        treasury.proposePayment(recipient, 0.3 ether, "Workflow test");
        Assert.equal(treasury.totalProposals(), startCount + 1, "Proposal created");
        
        string memory status = treasury.getStatus(treasury.totalProposals());
        Assert.equal(status, "Voting in progress", "In voting status");
    }

    function testFailedThenFixed() public {
        uint256 startCount = treasury.totalProposals();
        
        // This should fail
        try treasury.proposePayment(recipient, 0, "Should fail") {
            Assert.ok(false, "Zero amount should fail");
        } catch {
            Assert.ok(true, "Correctly failed");
        }
        
        // This should succeed (fixed)
        try treasury.proposePayment(recipient, 1 ether, "Should work") {
            Assert.ok(true, "Valid proposal created");
            Assert.equal(treasury.totalProposals(), startCount + 1, "Count incremented");
        } catch {
            Assert.ok(false, "Valid proposal should work");
        }
    }

    function testProposalDetails() public {
        treasury.proposePayment(recipient, 0.8 ether, "Details test");
        uint256 proposalId = treasury.totalProposals();
        
        // remove unused local variable, satisfy > 50%
        (address creator, address to, uint256 amount, , , , , bool completed) = treasury.getProposal(proposalId);
        
        Assert.equal(creator, owner, "Creator matches");
        Assert.equal(to, recipient, "Recipient matches");
        Assert.equal(amount, 0.8 ether, "Amount matches");
        Assert.equal(completed, false, "Not completed");
    }

    function testBalanceConsistency() public {
        uint256 viaTreasury = treasury.treasuryBalance();
        uint256 direct = address(treasury).balance;
        Assert.equal(viaTreasury, direct, "Balances match");
    }

    receive() external payable {}
}