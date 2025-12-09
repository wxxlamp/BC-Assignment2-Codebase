// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol"; // Remix testing framework
import "remix_accounts.sol";
import "../contracts/Q3.sol"; // Your TreasuryManager contract

contract TreasuryManagerTest {
    TreasuryManager treasury;
    address owner;
    address member1;
    address member2;
    address member3;
    address nonMember;
    address recipient;
    
    uint256 initialVotingPower = 1000;
    
    // One-time initialization - 一次性初始化
    function beforeAll() public {
        treasury = new TreasuryManager();
        owner = TestsAccounts.getAccount(0);
        member1 = TestsAccounts.getAccount(1);
        member2 = TestsAccounts.getAccount(2);
        member3 = TestsAccounts.getAccount(3);
        nonMember = TestsAccounts.getAccount(4);
        recipient = TestsAccounts.getAccount(5);
        
        // Set up voting power for members - 为成员设置投票权
        treasury.updateVotingPower(member1, 500);
        treasury.updateVotingPower(member2, 300);
        treasury.updateVotingPower(member3, 200);
        
        // Fund the treasury - 为金库提供资金
        payable(address(treasury)).transfer(5 ether);
    }
    
    /// Test constructor initialization - 测试构造函数初始化
    function testConstructor() public {
        Assert.equal(treasury.owner(), owner, "Owner should be set correctly");
        Assert.equal(treasury.getVotingPower(owner), initialVotingPower, "Owner should have initial voting power");
    }
    
    /// Test receive function - 测试接收以太币功能
    function testReceiveFunction() public {
        uint256 initialBalance = address(treasury).balance;
        payable(address(treasury)).transfer(1 ether);
        uint256 newBalance = address(treasury).balance;
        Assert.equal(newBalance, initialBalance + 1 ether, "Treasury should receive ETH");
    }
    
    /// Test create proposal - 测试创建提案
    function testCreateProposal() public {
        /// #sender: account(1)
        uint256 proposalId = treasury.proposeTransfer(recipient, 1 ether, "Test proposal");
        
        Assert.equal(proposalId, 0, "First proposal should have ID 0");
        
        // Check proposal details - 检查提案详情
        (
            address proposer,
            address proposalRecipient,
            uint256 amount,
            string memory description,
            uint256 forVotes,
            uint256 againstVotes,
            uint256 startTime,
            uint256 endTime,
            bool executed
        ) = treasury.getProposal(proposalId);
        
        Assert.equal(proposer, member1, "Proposer should be member1");
        Assert.equal(proposalRecipient, recipient, "Recipient should match");
        Assert.equal(amount, 1 ether, "Amount should be 1 ether");
        Assert.equal(bytes(description).length > 0, true, "Description should not be empty");
        Assert.equal(executed, false, "Proposal should not be executed initially");
    }
    
    /// Test create proposal with insufficient balance - 测试余额不足时创建提案
    function testCreateProposalInsufficientBalance() public {
        /// #sender: account(1)
        try treasury.proposeTransfer(recipient, 10 ether, "Large proposal") {
            Assert.ok(false, "Should fail with insufficient balance");
        } catch {
            Assert.ok(true, "Correctly failed with insufficient balance");
        }
    }
    
    /// Test create proposal by non-member - 测试非成员创建提案
    function testCreateProposalNonMember() public {
        /// #sender: account(4)
        try treasury.proposeTransfer(recipient, 1 ether, "Non-member proposal") {
            Assert.ok(false, "Non-member should not create proposal");
        } catch {
            Assert.ok(true, "Correctly prevented non-member from creating proposal");
        }
    }
    
    /// Test voting on proposal - 测试投票
    function testVoteOnProposal() public {
        // Create a proposal first - 先创建提案
        /// #sender: account(1)
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.5 ether, "Voting test");
        
        // Member2 votes for - member2投赞成票
        /// #sender: account(2)
        treasury.vote(proposalId, true);
        
        // Member3 votes against - member3投反对票
        /// #sender: account(3)
        treasury.vote(proposalId, false);
        
        // Check vote counts - 检查投票计数
        (, , , , uint256 forVotes, uint256 againstVotes, , , ) = treasury.getProposal(proposalId);
        
        Assert.equal(forVotes, 300, "For votes should be 300 (member2's power)");
        Assert.equal(againstVotes, 200, "Against votes should be 200 (member3's power)");
    }
    
    /// Test double voting prevention - 测试防止重复投票
    function testDoubleVoting() public {
        /// #sender: account(1)
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Double voting test");
        
        /// #sender: account(2)
        treasury.vote(proposalId, true);
        
        /// #sender: account(2)
        try treasury.vote(proposalId, false) {
            Assert.ok(false, "Should not allow double voting");
        } catch {
            Assert.ok(true, "Correctly prevented double voting");
        }
    }
    
    /// Test voting by non-member - 测试非成员投票
    function testVoteByNonMember() public {
        /// #sender: account(1)
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Non-member voting test");
        
        /// #sender: account(4)
        try treasury.vote(proposalId, true) {
            Assert.ok(false, "Non-member should not vote");
        } catch {
            Assert.ok(true, "Correctly prevented non-member from voting");
        }
    }
    
    /// Test update voting power - 测试更新投票权
    function testUpdateVotingPower() public {
        uint256 newPower = 800;
        treasury.updateVotingPower(member1, newPower);
        
        uint256 currentPower = treasury.getVotingPower(member1);
        Assert.equal(currentPower, newPower, "Voting power should be updated");
        
        // Check total voting power - 检查总投票权
        uint256 totalPower = treasury.totalVotingPower();
        Assert.ok(totalPower >= newPower, "Total voting power should reflect update");
    }
    
    /// Test update voting power by non-owner - 测试非所有者更新投票权
    function testUpdateVotingPowerNonOwner() public {
        /// #sender: account(1)
        try treasury.updateVotingPower(member2, 500) {
            Assert.ok(false, "Non-owner should not update voting power");
        } catch {
            Assert.ok(true, "Correctly prevented non-owner from updating voting power");
        }
    }
    
    /// Test get treasury balance - 测试获取金库余额
    function testGetTreasuryBalance() public {
        uint256 balance = treasury.getTreasuryBalance();
        Assert.ok(balance > 0, "Treasury should have positive balance");
    }
    
    /// Test get voting power - 测试获取投票权
    function testGetVotingPower() public {
        uint256 power1 = treasury.getVotingPower(member1);
        uint256 power2 = treasury.getVotingPower(member2);
        uint256 power3 = treasury.getVotingPower(member3);
        
        Assert.ok(power1 > 0, "Member1 should have voting power");
        Assert.ok(power2 > 0, "Member2 should have voting power");
        Assert.ok(power3 > 0, "Member3 should have voting power");
    }
    
    /// Test proposal execution - 测试提案执行
    function testProposalExecution() public {
        // Create a proposal that will pass - 创建一个会通过的提案
        /// #sender: account(1)
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Execution test");
        
        // All members vote for to reach quorum - 所有成员投赞成票以达到法定人数
        /// #sender: account(1)
        treasury.vote(proposalId, true); // 500 votes
        
        /// #sender: account(2)
        treasury.vote(proposalId, true); // 300 votes
        
        /// #sender: account(3)
        treasury.vote(proposalId, true); // 200 votes
        // Total: 1000 votes, quorum reached
        
        // Execute the proposal - 执行提案
        treasury.executeTransfer(proposalId);
        
        // Check if executed - 检查是否已执行
        (, , , , , , , , bool executed) = treasury.getProposal(proposalId);
        Assert.equal(executed, true, "Proposal should be executed");
    }
    
    /// Test proposal execution by non-owner - 测试非所有者执行提案
    function testProposalExecutionNonOwner() public {
        /// #sender: account(1)
        uint256 proposalId = treasury.proposeTransfer(recipient, 0.1 ether, "Non-owner execution test");
        
        /// #sender: account(2)
        treasury.vote(proposalId, true);
        
        /// #sender: account(3)
        treasury.vote(proposalId, true);
        
        /// #sender: account(1)
        try treasury.executeTransfer(proposalId) {
            Assert.ok(false, "Non-owner should not execute proposal");
        } catch {
            Assert.ok(true, "Correctly prevented non-owner from executing proposal");
        }
    }
    
    /// Test invalid proposal ID - 测试无效提案ID
    function testInvalidProposalId() public {
        try treasury.getProposal(999) {
            Assert.ok(false, "Should not get invalid proposal");
        } catch {
            Assert.ok(true, "Correctly rejected invalid proposal ID");
        }
    }
    
    /// Test create proposal with zero amount - 测试创建零金额提案
    function testCreateProposalZeroAmount() public {
        /// #sender: account(1)
        try treasury.proposeTransfer(recipient, 0, "Zero amount") {
            Assert.ok(false, "Should not create zero amount proposal");
        } catch {
            Assert.ok(true, "Correctly rejected zero amount proposal");
        }
    }
    
    /// Test create proposal with empty description - 测试创建空描述提案
    function testCreateProposalEmptyDescription() public {
        /// #sender: account(1)
        try treasury.proposeTransfer(recipient, 1 ether, "") {
            Assert.ok(false, "Should not create proposal with empty description");
        } catch {
            Assert.ok(true, "Correctly rejected empty description");
        }
    }
    
    /// Test create proposal to zero address - 测试创建向零地址的提案
    function testCreateProposalZeroAddress() public {
        /// #sender: account(1)
        try treasury.proposeTransfer(address(0), 1 ether, "Zero address") {
            Assert.ok(false, "Should not create proposal to zero address");
        } catch {
            Assert.ok(true, "Correctly rejected zero address recipient");
        }
    }
    
    // Receive ether to fund tests - 接收以太币以资助测试
    receive() external payable {}
}