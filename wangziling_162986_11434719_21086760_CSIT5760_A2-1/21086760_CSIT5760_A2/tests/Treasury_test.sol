// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

import "remix_tests.sol";
// Ensure this path matches your file name exactly (same folder)
import "./Q3_TreasuryManagement.sol"; 

contract TreasuryTest {
    TreasuryManagement treasury;
    address payable receiver = payable(address(0xAA)); 

    function beforeAll() public {
        // Deploy the contract
        treasury = new TreasuryManagement();
    }

    // Test 1: Check initial voting power (No funds needed)
    function checkVotingPower() public {
        Assert.equal(treasury.votingPower(address(this)), uint256(100), "Initial voting power should be 100");
    }

    // Test 2: Fund treasury, Create Proposal, and Vote
    // CRITICAL FIX: This tag tells Remix to send 200 Wei to this function
    /// #value: 200
    function testFundAndPropose() public payable {
        // 1. Fund the treasury (we now have balance thanks to #value)
        (bool sent,) = address(treasury).call{value: 100 wei}("");
        if(!sent) revert("Funding failed");

        // 2. Create proposal
        treasury.proposeTransfer(receiver, 10 wei, "Pay supplier");
        
        // 3. Vote YES
        treasury.vote(0, true); 
        
        // 4. Verify votes
        (,,,, uint256 yesVotes,,) = treasury.getProposal(0);
        Assert.equal(yesVotes, uint256(100), "Vote count mismatch");
    }
    
    // Test 3: Execute the proposal
    function testExecute() public {
        treasury.executeTransfer(0);
        
        (,,,,,, bool executed) = treasury.getProposal(0);
        Assert.equal(executed, true, "Proposal should be executed");
    }
}