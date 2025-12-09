// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.4.22 <0.9.0;

// This import is automatically injected by Remix
import "remix_tests.sol";

// This import is required to use custom transaction context
// Although it may fail compilation in 'Solidity Compiler' plugin
// But it will work fine in 'Solidity Unit Testing' plugin
import "remix_accounts.sol";
import "../Treasury Management.sol";

// File name has to end with '_test.sol', this file can contain more than one testSuite contracts
contract testSuite3 is TreasuryTokenGov {
    constructor() TreasuryTokenGov() {
        _mint(address(this), 1000 ether);

        address acc0 = TestsAccounts.getAccount(0);
        address acc1 = TestsAccounts.getAccount(1);
        address acc2 = TestsAccounts.getAccount(2);

        _mint(acc0, 1);
        _mint(acc1, 1);
        _mint(acc2, 1);

        // Give voting power at deployment block K
        _delegate(address(this), address(this));
        _delegate(acc0, acc0);
        _delegate(acc1, acc1);
        _delegate(acc2, acc2);
    }
//pass
    function checkpropose() public {
        // Now address(this) has votes, so this will pass the NoVotingPower check
        this.proposeTransfer(TestsAccounts.getAccount(0), 100, "testproposal");
        address expectedTo = TestsAccounts.getAccount(0);
        uint256 expectedAmount = 100;
        TreasuryTokenGov.ProposalView memory p = this.getProposal(0);

        Assert.equal(p.to, expectedTo, "proposal.to should match");
        Assert.equal(p.amount, expectedAmount, "proposal.amount should match");
        Assert.equal(p.executed, false, "executed should be false");
    }
    //pass

    /// #sender: account-1
    function checkVote() public {
        Assert.equal(
            getVotes(TestsAccounts.getAccount(1)),
            1,
            "There should have 1 voting power for user 1"
        );
        vote(0, true);
        TreasuryTokenGov.ProposalView memory p = this.getProposal(0);
        Assert.equal(p.forVotes, 1, "executed should be false");
    }
    //pass

    function checkhasvoted() public {
        bool vote=this.hasVoted(0,TestsAccounts.getAccount(1));
        Assert.equal(vote, true, "Account should have been voted");

    }
    //pass

    function checkmajority()public{
        bool maj=this.isMajorityReached(0);
         Assert.equal(maj, false, "Majority should be false");

    }

//pass

    /// #value: 100
    function fundTreasury() public payable {
        // No body needed, just sending ETH to address(this)
        Assert.equal(
            address(this).balance,
            100,
            "Treasury should have 100 wei"
        );
    }
//pass

    function checkexecutetransfer() public {
        this.executeTransfer(0);
        TreasuryTokenGov.ProposalView memory p = this.getProposal(0);
        Assert.equal(p.executed, true, "executed should be true");
    }
    //pass

        function checkproposecancel() public {
        // Now address(this) has votes, so this will pass the NoVotingPower check
        this.proposeTransfer(TestsAccounts.getAccount(0), 100, "testproposal");
        address expectedTo = TestsAccounts.getAccount(0);
        uint256 expectedAmount = 100;
        TreasuryTokenGov.ProposalView memory p = this.getProposal(1);

        Assert.equal(p.to, expectedTo, "proposal.to should match");
        Assert.equal(p.amount, expectedAmount, "proposal.amount should match");
        Assert.equal(p.executed, false, "executed should be false");
    }
    //pass

    function checkcanel() public{
        this.cancelProposal(1);
         TreasuryTokenGov.ProposalView memory p = this.getProposal(1);
        Assert.equal(p.canceled, true, "proposal.canceled should be true");
    }


   
}
