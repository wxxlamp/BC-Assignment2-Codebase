// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "remix_tests.sol"; 
import "remix_accounts.sol"; 
import "../contracts/Treasury.sol"; 

contract TreasuryTest is Treasury {

    //test account
    address user1;
    address user2;
    address user3;
    address userWithoutTokens;
    
    //initial token supply
    uint256 constant INITIAL_TOKEN_SUPPLY = 1000000;

    //test amount for future use
    uint256 constant TEST_PROPOSAL_AMOUNT = 1000;

    constructor() Treasury(0,INITIAL_TOKEN_SUPPLY){
        
    }
    //initialize with 1000000 wei
    /// #value: 1000000
    function beforeAll() public payable {
        //initialize test account
        user1 = TestsAccounts.getAccount(1);
        user2 = TestsAccounts.getAccount(2);
        user3 = TestsAccounts.getAccount(3);
        userWithoutTokens = TestsAccounts.getAccount(4);
        //
        owner = address(this);
        totalSupply = INITIAL_TOKEN_SUPPLY;
        balance[owner] = INITIAL_TOKEN_SUPPLY;
        proposal_count = 0;
        
    }
    
    //TEST1: test initialization
    function testInitialState() public {
        Assert.equal(owner, address(this), "Owner should be test contract");
        Assert.equal(getSharedFund(), 1000000, "Shared fund should be initialized");
        Assert.equal(totalSupply, INITIAL_TOKEN_SUPPLY, "Total token supply should be correct");
        Assert.equal(balance[owner], INITIAL_TOKEN_SUPPLY, "Owner should have all initial tokens");
        Assert.equal(proposal_count, 0, "Initial proposal count should be 0");
    }
    
    //TEST2: this transfer to user1, user2
    function testTokenTransferToUser1() public {
        uint256 transferAmount = 100000;
        //transfer to user1
        this.transfer(user1, transferAmount);
        
        uint256 ownerBalance = balance[owner];
        uint256 user1Balance = balance[user1];
        //check after transfer
        Assert.equal(ownerBalance, INITIAL_TOKEN_SUPPLY - transferAmount, "Owner balance should decrease");
        Assert.equal(user1Balance, transferAmount, "User1 should receive tokens");
        //transfer to user2
        this.transfer(user2, transferAmount);
        //check user2 balance
        uint256 user2Balance = balance[user2];
        Assert.equal(user2Balance, transferAmount, "User2 should receive tokens");


    }
    
    //TEST3: test token approve()
    function testTokenApprove() public {
        uint256 approveAmount = 50000;
        //owner approve owner 
        this.approve(address(this), approveAmount);
        //check allowance
        uint256 allowanceAmount = allowance[address(this)][address(this)];
        Assert.equal(allowanceAmount, approveAmount, "User3 should be approved to spend user1's tokens");
    }
    
    //TEST4: test transferFrom()- owner transfer from owner to user3
    function testTransferFrom() public {
        uint256 transferAmount = 50000;
        
        uint256 thisBalanceBefore = balance[address(this)];
        //owner transfer from owner to user3
        this.transferFrom(address(this), user3, transferAmount);
        
        uint256 thisBalanceAfter = balance[address(this)];
        uint256 user3Balance = balance[user3];
        
        //check status after transfer
        Assert.equal(thisBalanceBefore, thisBalanceAfter+50000, "this.balance reduce");
        Assert.equal(user3Balance, transferAmount, "User3 should receive tokens from user1");
    }
    
    //TEST5: test create proposal
    function testCreateProposal() public {
        string memory description = "Test proposal for funding";
        //propose transfer
        uint256 proposalId = proposeTransfer(user2, TEST_PROPOSAL_AMOUNT, description);
        //check proposal status after creation
        Assert.equal(proposalId, 1, "First proposal should have ID 1");
        Assert.equal(proposal_count, 1, "Proposal count should be 1");
        
        
        proposal memory p = proposals[proposalId];
        Assert.equal(p.proposalId, proposalId, "Proposal ID should match");
        Assert.equal(p.to, user2, "Recipient should be user2");
        Assert.equal(p.amount, TEST_PROPOSAL_AMOUNT, "Amount should match");
        Assert.equal(p.done, false, "Proposal should not be executed");
    }
    
    //TEST6: test vote: user1 supports
    /// #sender: account-1 
    function testUser1VoteFor() public {
        uint256 proposalId = 1;
        //vote for 
        vote(proposalId, true);
        //check vote status of proposal after voting
        Assert.equal(forvotes[proposalId], 100000, "For votes should equal user1's token balance");
        Assert.equal(voted[proposalId][user1], true, "User1 should be marked as voted");
    }
    
    //TEST7: test vote: user2 votes against
    /// #sender: account-2
    function testUser2VoteAgainst() public {
        uint256 proposalId = 1;
        //vote against
        vote(proposalId, false);
        //check vote status of proposal after voting
        Assert.equal(againstvotes[proposalId], 100000, "Against votes should equal user2's token balance");
        Assert.equal(voted[proposalId][user2], true, "User2 should be marked as voted");
    }
    
    //TEST8: test delegate vote: user3 delegate user1
    /// #sender: account-3
    function testUser3DelegateVote() public {
        uint256 proposalId = 1;
        
        delegateOthers(proposalId, user1);
        
        Assert.equal(delegateVote[user3][proposalId], user1, "User3 should delegate to user1");
    }
    
    //TEST9: user1 vote on behalf of user3
    /// #sender: account-1
    function testUser1VoteForUser3() public {
        uint256 proposalId = 1;
        
        voteForOthers(proposalId, user3, true);
        //check vote status after delegated vote
        Assert.equal(forvotes[proposalId], 150000, "For votes should include user1 and user3's tokens");
        Assert.equal(voted[proposalId][user3], true, "User3 should be marked as voted through delegation");
    }
    
    //TEST10: this(owner) vote for proposal to make it executed
    function testOwnerVoteToPassProposal() public {
        uint256 proposalId = 1;
        
        //owner supports
        this.vote(proposalId, true);
        
        //check vote status after owner voting
        uint256 expectedForVotes = balance[owner] + 150000; // owner + user1+user3
        Assert.equal(forvotes[proposalId], expectedForVotes, "Total for votes should meet threshold");
        Assert.equal(proposals[proposalId].done, true, "Proposal should be executed after threshold reached");
    }
    
    //TEST11: check funds balance after proposal executed 
    function testFundsAfterProposalExecution() public {
        uint256 sharedFundAfter = getSharedFund();
        Assert.equal(sharedFundAfter, 1000000 - TEST_PROPOSAL_AMOUNT, "Shared fund should be reduced by proposal amount");
    }
    
    //TEST12: test ownership transfer
    /// #sender: account-1
    function testChangeOwner() public {
        address newOwner = user1;
        
        this.changeOwner(newOwner);
        //check new owner
        Assert.equal(owner, newOwner, "Owner should be changed to new address");
        
        //return ownership
        changeOwner(address(this));
        Assert.equal(owner, address(this), "Owner should be restored to original");
    }

  
    //TEST13: test mint tokens
    function testMintTokens() public {
        uint256 mintAmount = 100000;
        uint256 initialSupply = totalSupply;
        
        this.mint(user1, mintAmount);
        
        uint256 finalSupply = totalSupply;
        uint256 user1Balance = balance[user1];
        
        Assert.equal(finalSupply, initialSupply + mintAmount, "Total supply should increase");
        Assert.equal(user1Balance, 100000 + mintAmount, "User1 should receive minted tokens");
    }
    
    //TEST14: test burn tokens
    function testBurnTokens() public {
        uint256 burnAmount = 50000;
        uint256 initialSupply = totalSupply;
        uint256 initialBalance = balance[address(this)];
        
        this.burn(burnAmount);
        
        uint256 finalSupply = totalSupply;
        uint256 finalBalance = balance[address(this)];
        
        Assert.equal(finalSupply, initialSupply - burnAmount, "Total supply should decrease");
        Assert.equal(finalBalance, initialBalance - burnAmount, "Owner balance should decrease");
    }
    
    //TEST15: multiple proposal
    function testMultipleProposals() public {
        //
        uint256 proposal1 = proposeTransfer(user1, 1000, "Proposal 1");
        uint256 proposal2 = proposeTransfer(user2, 2000, "Proposal 2");
        uint256 proposal3 = proposeTransfer(user3, 3000, "Proposal 3");
        
        Assert.equal(proposal1, 2, "Proposal 1 should have ID 2");
        Assert.equal(proposal2, 3, "Proposal 2 should have ID 3");
        Assert.equal(proposal3, 4, "Proposal 3 should have ID 4");
        Assert.equal(proposal_count, 4, "Should have 4 proposals total");
    }
    
    
    //TEST16: get proposal info
    function testGetProposalDetails() public {
        uint256 proposalId = 1;
        (
            uint256 _proposalId,
            address _to,
            uint256 _amount,
            string memory _description,
            bool _done,
            uint256 _forVotedPower,
            uint256 _againstVotedPower
        ) = getProposal(proposalId);
        
        Assert.equal(_proposalId, proposalId, "Proposal ID should match");
        Assert.equal(_to, user2, "Recipient should be user2");
        Assert.equal(_amount, TEST_PROPOSAL_AMOUNT, "Amount should match");
        Assert.equal(_done, true, "Proposal should be executed");
        Assert.equal(_forVotedPower > 0, true, "Should have for votes");
    }
    
    //TEST17: get token balance of users
    function testGetTokenBalance() public {
        uint256 user1Balance = getTokenBalance(user1);
        uint256 user2Balance = getTokenBalance(user2);
        uint256 user3Balance = getTokenBalance(user3);
        
        Assert.equal(user1Balance > 0, true, "User1 should have tokens");
        Assert.equal(user2Balance > 0, true, "User2 should have tokens");
        Assert.equal(user3Balance > 0, true, "User3 should have tokens");
    }
    
    //TEST18: get totalSupply
    function testGetTotalTokenNum() public {
        uint256 totalTokens = getTotalTokenNum();
        Assert.equal(totalTokens, totalSupply, "Total token number should match total supply");
    }
    
    //TEST19: test get total shared fund amount
    function testGetSharedFund() public {
        uint256 sharedFund = getSharedFund();
        Assert.equal(sharedFund, address(this).balance, "Shared fund should match contract balance");
    }
    
}