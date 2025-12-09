// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.4.22 <0.9.0;

import "remix_tests.sol";
import "remix_accounts.sol";
import "./HW1Q3.sol";

// Mock ERC20 token for testing the treasury
contract MockVotingToken {
    string public name = "GovernanceToken";
    string public symbol = "GOV";
    uint8 public decimals = 18;
    uint256 public totalSupply;
    
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    
    constructor(uint256 _totalSupply) {
        totalSupply = _totalSupply;
        balanceOf[msg.sender] = _totalSupply;
        emit Transfer(address(0), msg.sender, _totalSupply);
    }
    
    function transfer(address to, uint256 value) public returns (bool) {
        require(balanceOf[msg.sender] >= value, "Insufficient balance");
        balanceOf[msg.sender] -= value;
        balanceOf[to] += value;
        emit Transfer(msg.sender, to, value);
        return true;
    }
    
    function approve(address spender, uint256 value) public returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }
    
    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        require(balanceOf[from] >= value, "Insufficient balance");
        require(allowance[from][msg.sender] >= value, "Allowance exceeded");
        balanceOf[from] -= value;
        balanceOf[to] += value;
        allowance[from][msg.sender] -= value;
        emit Transfer(from, to, value);
        return true;
    }
}

contract HW1Q3_test {
    DecentralizedTreasury treasury;
    MockVotingToken votingToken;
    
    address admin;
    address member1;
    address member2;
    address member3;
    address nonMember;
    address recipient;
    
    uint256 initialTokenSupply = 100000 * 10**18; // 100,000 tokens

    /// 'beforeAll' runs before all other tests
    function beforeAll() public {
        // Get test accounts
        admin = TestsAccounts.getAccount(0);
        member1 = TestsAccounts.getAccount(1);
        member2 = TestsAccounts.getAccount(2);
        member3 = TestsAccounts.getAccount(3);
        nonMember = TestsAccounts.getAccount(4);
        recipient = TestsAccounts.getAccount(5);

        // Deploy voting token
        votingToken = new MockVotingToken(initialTokenSupply);
        
        // Distribute tokens to create members with voting power
        votingToken.transfer(member1, 10000 * 10**18); // 10,000 tokens
        votingToken.transfer(member2, 20000 * 10**18); // 20,000 tokens
        votingToken.transfer(member3, 30000 * 10**18); // 30,000 tokens

        // Deploy treasury contract
        treasury = new DecentralizedTreasury(address(votingToken));
        
        // Fund the treasury with ETH for testing proposals
        payable(address(treasury)).transfer(5 ether);
    }

    /// Test contract deployment and initialization
    function testContractDeployment() public {
        Assert.equal(treasury.admin(), address(this), "Admin should be set to deployer");
        Assert.equal(address(treasury.votingToken()), address(votingToken), "Voting token address should be set correctly");
        
        // Test treasury received ETH
        uint256 treasuryBalance = treasury.getTreasuryBalance();
        Assert.ok(treasuryBalance >= 5 ether, "Treasury should have received ETH");
    }

    /// Test proposal creation by token holder
    /// #sender: account-1
    function testProposalCreationByMember() public {
        uint256 initialProposalCount = treasury.proposalCount();
        uint256 transferAmount = 1 ether;
        
        uint256 proposalId = treasury.proposeTransfer(
            recipient, 
            transferAmount, 
            "Funding proposal for project development"
        );
        
        uint256 finalProposalCount = treasury.proposalCount();
        Assert.equal(finalProposalCount, initialProposalCount + 1, "Proposal count should increment");
        Assert.equal(proposalId, initialProposalCount, "Returned proposal ID should match new proposal count");
    }

    /// Test non-member cannot create proposal
    /// #sender: account-4
    function testNonMemberCannotCreateProposal() public {
        try treasury.proposeTransfer(recipient, 1 ether, "Unauthorized proposal") {
            Assert.ok(false, "Non-member should not be able to create proposal");
        } catch Error(string memory reason) {
            Assert.equal(reason, "only token holder", "Should revert with 'only token holder' error");
        }
    }

    /// Test proposal validation - zero address
    /// #sender: account-1
    function testProposalZeroAddressValidation() public {
        try treasury.proposeTransfer(address(0), 1 ether, "Test zero address") {
            Assert.ok(false, "Proposal with zero address should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "to=0", "Should revert with 'to=0' error");
        }
    }

    /// Test proposal validation - zero amount
    /// #sender: account-1
    function testProposalZeroAmountValidation() public {
        try treasury.proposeTransfer(recipient, 0, "Test zero amount") {
            Assert.ok(false, "Proposal with zero amount should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "amount=0", "Should revert with 'amount=0' error");
        }
    }

    /// Test proposal validation - empty description
    /// #sender: account-1
    function testProposalEmptyDescriptionValidation() public {
        try treasury.proposeTransfer(recipient, 1 ether, "") {
            Assert.ok(false, "Proposal with empty description should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "empty desc", "Should revert with 'empty desc' error");
        }
    }

    /// Test proposal validation - insufficient treasury balance
    /// #sender: account-1
    function testProposalInsufficientTreasuryValidation() public {
        try treasury.proposeTransfer(recipient, 100 ether, "Large funding request") {
            Assert.ok(false, "Proposal exceeding treasury balance should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "treasury insufficient", "Should revert with 'treasury insufficient' error");
        }
    }

    /// Test voting functionality
    /// #sender: account-1
    function testVotingYes() public {
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.5 ether, "Voting test proposal");
        
        treasury.vote(proposalId, true);
        
        bool hasVoted = treasury.hasVotedInProposal(proposalId, member1);
        uint256 recordedVotingPower = treasury.getVotingPower(proposalId, member1);
        
        Assert.equal(hasVoted, true, "Voter should be marked as voted");
        Assert.equal(recordedVotingPower, 10000 * 10**18, "Voting power should be recorded correctly");
    }

    /// Test voting functionality - no vote
    /// #sender: account-2
    function testVotingNo() public {
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.5 ether, "No vote test proposal");
        
        treasury.vote(proposalId, false);
        
        bool hasVoted = treasury.hasVotedInProposal(proposalId, member2);
        uint256 recordedVotingPower = treasury.getVotingPower(proposalId, member2);
        
        Assert.equal(hasVoted, true, "Voter should be marked as voted");
        Assert.equal(recordedVotingPower, 20000 * 10**18, "Voting power should be recorded correctly");
    }

    /// Test double voting prevention
    /// #sender: account-1
    function testDoubleVotingPrevention() public {
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Double voting test");
        
        // First vote should succeed
        treasury.vote(proposalId, true);
        
        // Second vote should fail
        try treasury.vote(proposalId, false) {
            Assert.ok(false, "Double voting should be prevented");
        } catch Error(string memory reason) {
            Assert.equal(reason, "already voted", "Should revert with 'already voted' error");
        }
    }

    /// Test voting without token balance
    /// #sender: account-4
    function testVotingWithoutTokens() public {
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "No tokens voting test");
        
        try treasury.vote(proposalId, true) {
            Assert.ok(false, "Voting without tokens should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "only token holder", "Should revert with 'only token holder' error");
        }
    }

    /// Test voting on non-existent proposal
    /// #sender: account-1
    function testVotingOnNonExistentProposal() public {
        try treasury.vote(9999, true) {
            Assert.ok(false, "Voting on non-existent proposal should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "proposal !exists", "Should revert with 'proposal !exists' error");
        }
    }

    /// Test admin functions - update quorum percentage
    function testUpdateQuorumPercentage() public {
        uint256 newQuorum = 30; // 30%
        
        treasury.setQuorumPercentage(newQuorum);
        
        // If no revert, the update was successful
        Assert.ok(true, "Quorum percentage should be updated successfully");
    }

    /// Test admin functions - invalid quorum percentage
    function testInvalidQuorumPercentage() public {
        // Test quorum > 100%
        try treasury.setQuorumPercentage(101) {
            Assert.ok(false, "Quorum > 100% should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "quorum>100", "Should revert with 'quorum>100' error");
        }
        
        // Test quorum < 10%
        try treasury.setQuorumPercentage(5) {
            Assert.ok(false, "Quorum < 10% should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "quorum<10", "Should revert with 'quorum<10' error");
        }
    }

    /// Test admin functions - update snapshot delay
    function testUpdateSnapshotDelay() public {
        uint256 newDelay = 3600; // 1 hour
        
        treasury.setSnapshotDelay(newDelay);
        
        // If no revert, the update was successful
        Assert.ok(true, "Snapshot delay should be updated successfully");
    }

    /// Test admin functions - emergency pause and resume
    function testEmergencyPauseAndResume() public {
        // Emergency pause
        treasury.emergencyPause();
        
        // Emergency resume
        treasury.emergencyResume();
        
        Assert.ok(true, "Emergency pause and resume should work");
    }

    /// Test two-step admin transfer
    function testAdminTransferProcess() public {
        address newAdmin = TestsAccounts.getAccount(6);
        
        // Propose new admin
        treasury.proposeNewAdmin(newAdmin);
        
        // If no revert, the process started successfully
        Assert.ok(true, "Admin transfer process should start successfully");
    }

    /// Test get proposal details
    function testGetProposalDetails() public {
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Get proposal details test");
        
        // Get proposal struct
        DecentralizedTreasury.Proposal memory p = treasury.getProposal(proposalId);
        
        Assert.equal(p.id, proposalId, "Proposal ID should match");
        Assert.equal(p.proposer, address(this), "Proposer should be correct");
        Assert.equal(p.to, recipient, "Recipient should match");
        Assert.equal(p.amount, 0.1 ether, "Amount should match");
        Assert.equal(p.executed, false, "Proposal should not be executed initially");
    }

    /// Test quorum calculation
    function testQuorumCalculation() public {
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Quorum calculation test");
        
        bool quorumMet = treasury.isQuorumMet(proposalId);
        Assert.equal(quorumMet, false, "Quorum should not be met for new proposal with no votes");
    }

    /// Test current voting power query
    function testCurrentVotingPower() public {
        uint256 votingPower = treasury.getCurrentVotingPower(member1);
        Assert.equal(votingPower, 10000 * 10**18, "Current voting power should match token balance");
    }

    /// Test treasury can receive ETH
    function testTreasuryCanReceiveETH() public {
        uint256 initialBalance = treasury.getTreasuryBalance();
        uint256 depositAmount = 1 ether;
        
        // Send ETH to treasury
        payable(address(treasury)).transfer(depositAmount);
        
        uint256 finalBalance = treasury.getTreasuryBalance();
        Assert.equal(finalBalance, initialBalance + depositAmount, "Treasury balance should increase after ETH deposit");
    }

    /// Test voting power snapshot at proposal creation
    function testVotingPowerSnapshot() public {
        uint256 initialTotalSupply = votingToken.totalSupply();
        
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Snapshot test");
        
        // Get proposal to check snapshot
        DecentralizedTreasury.Proposal memory p = treasury.getProposal(proposalId);
        
        Assert.equal(p.totalVotingPowerSnapshot, initialTotalSupply, "Snapshot should capture total supply at proposal creation");
    }

    /// Test basic success cases from template
    function checkSuccess() public {
        Assert.ok(2 == 2, 'should be true');
        Assert.greaterThan(uint(2), uint(1), "2 should be greater than 1");
        Assert.lesserThan(uint(2), uint(3), "2 should be lesser than 3");
    }

    /// Test with return value
    function checkSuccess2() public pure returns (bool) {
        return true;
    }
    
    /// Expected failure test
    function checkFailure() public {
        Assert.notEqual(uint(1), uint(2), "1 should not be equal to 2");
    }

    // Helper function to receive ETH for funding treasury
    receive() external payable {}
}