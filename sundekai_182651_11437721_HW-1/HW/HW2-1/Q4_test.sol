// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "remix_tests.sol"; // Remix testing framework
import "remix_accounts.sol";
import "../contracts/Q4.sol"; // Your TreasuryManager contract

contract MultiSigEscrowTest {
    MultiSigEscrow escrow;
    address buyer;
    address seller;
    address mediator;
    address thirdParty;
    
    uint256 depositValue = 1 ether;
    
    // One-time initialization - 一次性初始化
    function beforeAll() public {
        buyer = TestsAccounts.getAccount(1);
        seller = TestsAccounts.getAccount(2);
        mediator = TestsAccounts.getAccount(3);
        thirdParty = TestsAccounts.getAccount(4);
        
        // Deploy escrow contract - 部署托管合约
        escrow = new MultiSigEscrow(buyer, seller, mediator);
        
        // Fund the buyer for deposit - 为买家提供存款资金
        payable(buyer).transfer(2 ether);
    }
    
    /// Test constructor initialization - 测试构造函数初始化
    function testConstructor() public {
        Assert.equal(escrow.buyer(), buyer, "Buyer should be set correctly");
        Assert.equal(escrow.seller(), seller, "Seller should be set correctly");
        Assert.equal(escrow.mediator(), mediator, "Mediator should be set correctly");
        Assert.equal(escrow.depositAmount(), 0, "Initial deposit should be zero");
        Assert.equal(escrow.fundsReleased(), false, "Funds should not be released initially");
    }
    
    /// Test constructor with invalid addresses - 测试无效地址的构造函数
    function testConstructorInvalidAddresses() public {
        // Test zero address - 测试零地址
        try new MultiSigEscrow(address(0), seller, mediator) {
            Assert.ok(false, "Should not allow zero buyer address");
        } catch {
            Assert.ok(true, "Correctly rejected zero buyer address");
        }
        
        // Test duplicate addresses - 测试重复地址
        try new MultiSigEscrow(buyer, buyer, mediator) {
            Assert.ok(false, "Should not allow duplicate addresses");
        } catch {
            Assert.ok(true, "Correctly rejected duplicate addresses");
        }
    }
    
    /// Test deposit functionality - 测试存款功能
    function testDeposit() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        Assert.equal(escrow.depositAmount(), depositValue, "Deposit amount should be recorded");
        Assert.equal(address(escrow).balance, depositValue, "Contract balance should match deposit");
    }
    
    /// Test deposit by non-buyer - 测试非买家存款
    function testDepositByNonBuyer() public {
        /// #sender: account(2)
        try escrow.deposit{value: depositValue}() {
            Assert.ok(false, "Only buyer should be able to deposit");
        } catch {
            Assert.ok(true, "Correctly prevented non-buyer from depositing");
        }
    }
    
    /// Test double deposit prevention - 测试防止重复存款
    function testDoubleDeposit() public {
        // First deposit - 首次存款
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        // Try second deposit - 尝试第二次存款
        /// #sender: account(1)
        try escrow.deposit{value: depositValue}() {
            Assert.ok(false, "Should not allow double deposit");
        } catch {
            Assert.ok(true, "Correctly prevented double deposit");
        }
    }
    
    /// Test deposit zero amount - 测试零金额存款
    function testDepositZeroAmount() public {
        /// #sender: account(1)
        try escrow.deposit{value: 0}() {
            Assert.ok(false, "Should not deposit zero amount");
        } catch {
            Assert.ok(true, "Correctly rejected zero amount deposit");
        }
    }
    
    /// Test approval by buyer - 测试买家批准
    function testApproveByBuyer() public {
        // Setup deposit first - 先设置存款
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        /// #sender: account(1)
        escrow.approveRelease();
        
        Assert.equal(escrow.approvalCount(), 1, "Approval count should be 1");
        Assert.equal(escrow.approvals(buyer), true, "Buyer should be recorded as approved");
    }
    
    /// Test approval by seller - 测试卖家批准
    function testApproveBySeller() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        /// #sender: account(2)
        escrow.approveRelease();
        
        Assert.equal(escrow.approvalCount(), 1, "Approval count should be 1");
        Assert.equal(escrow.approvals(seller), true, "Seller should be recorded as approved");
    }
    
    /// Test approval by mediator - 测试中介批准
    function testApproveByMediator() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        /// #sender: account(3)
        escrow.approveRelease();
        
        Assert.equal(escrow.approvalCount(), 1, "Approval count should be 1");
        Assert.equal(escrow.approvals(mediator), true, "Mediator should be recorded as approved");
    }
    
    /// Test approval by third party - 测试第三方批准
    function testApproveByThirdParty() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        /// #sender: account(4)
        try escrow.approveRelease() {
            Assert.ok(false, "Third party should not approve");
        } catch {
            Assert.ok(true, "Correctly prevented third party approval");
        }
    }
    
    /// Test double approval prevention - 测试防止重复批准
    function testDoubleApproval() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        /// #sender: account(1)
        escrow.approveRelease();
        
        /// #sender: account(1)
        try escrow.approveRelease() {
            Assert.ok(false, "Should not allow double approval");
        } catch {
            Assert.ok(true, "Correctly prevented double approval");
        }
    }
    
    /// Test automatic release with two approvals - 测试两个批准后自动释放
    function testAutomaticRelease() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        uint256 sellerBalanceBefore = seller.balance;
        
        // First approval - 第一个批准
        /// #sender: account(1)
        escrow.approveRelease();
        
        // Second approval triggers automatic release - 第二个批准触发自动释放
        /// #sender: account(2)
        escrow.approveRelease();
        
        Assert.equal(escrow.fundsReleased(), true, "Funds should be released");
        Assert.equal(escrow.approvalCount(), 2, "Should have 2 approvals");
        Assert.equal(seller.balance, sellerBalanceBefore + depositValue, "Seller should receive funds");
    }
    
    /// Test manual finalize release - 测试手动最终释放
    function testManualFinalizeRelease() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        uint256 sellerBalanceBefore = seller.balance;
        
        // Two approvals - 两个批准
       /// #sender: account(1)
        escrow.approveRelease();
        
        /// #sender: account(2)
        escrow.approveRelease();
        
        // Manual finalize (though already auto-finalized) - 手动最终确定（尽管已自动完成）
        /// #sender: account(3)
        escrow.finalizeRelease();
        
        Assert.equal(escrow.fundsReleased(), true, "Funds should be released");
        Assert.equal(seller.balance, sellerBalanceBefore + depositValue, "Seller should receive funds");
    }
    
    /// Test finalize without sufficient approvals - 测试不足批准时最终确定
    function testFinalizeWithoutSufficientApprovals() public {
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        // Only one approval - 只有一个批准
        /// #sender: account(1)
        escrow.approveRelease();
        
        /// #sender: account(1)
        try escrow.finalizeRelease() {
            Assert.ok(false, "Should not finalize with only one approval");
        } catch {
            Assert.ok(true, "Correctly prevented finalize with insufficient approvals");
        }
    }
    
    /// Test get escrow status - 测试获取托管状态
    function testGetEscrowStatus() public {
        // Initial status should be Pending - 初始状态应为Pending
        string memory status1 = escrow.getEscrowStatus();
        Assert.equal(status1, "Pending", "Initial status should be Pending");
        
        // After deposit - 存款后
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        string memory status2 = escrow.getEscrowStatus();
        Assert.equal(status2, "Pending", "Status after deposit should be Pending");
        
        // After two approvals - 两个批准后
        /// #sender: account(1)
        escrow.approveRelease();
        
       /// #sender: account(2)
        escrow.approveRelease();
        
        string memory status3 = escrow.getEscrowStatus();
        Assert.equal(status3, "Funds Released", "Status after release should be Funds Released");
    }
    
    /// Test get balance - 测试获取余额
    function testGetBalance() public {
        uint256 initialBalance = escrow.getBalance();
        Assert.equal(initialBalance, 0, "Initial balance should be zero");
        
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        uint256 newBalance = escrow.getBalance();
        Assert.equal(newBalance, depositValue, "Balance should match deposit amount");
    }
    
    /// Test approval without deposit - 测试无存款时批准
    function testApproveWithoutDeposit() public {
        /// #sender: account(1)
        try escrow.approveRelease() {
            Assert.ok(false, "Should not approve without deposit");
        } catch {
            Assert.ok(true, "Correctly prevented approval without deposit");
        }
    }
    
    /// Test operations after funds released - 测试资金释放后的操作
    function testOperationsAfterRelease() public {
        // Setup and release funds - 设置并释放资金
        /// #sender: account(1)
        escrow.deposit{value: depositValue}();
        
        /// #sender: account(1)
        escrow.approveRelease();
        
       /// #sender: account(2)
        escrow.approveRelease(); // This triggers release - 这会触发释放
        
        // Try to deposit after release - 尝试在释放后存款
        /// #sender: account(1)
        try escrow.deposit{value: depositValue}() {
            Assert.ok(false, "Should not deposit after release");
        } catch {
            Assert.ok(true, "Correctly prevented deposit after release");
        }
        
        // Try to approve after release - 尝试在释放后批准
        /// #sender: account(3)
        try escrow.approveRelease() {
            Assert.ok(false, "Should not approve after release");
        } catch {
            Assert.ok(true, "Correctly prevented approval after release");
        }
    }
    
    // Receive ether to fund tests - 接收以太币以资助测试
    receive() external payable {}
}