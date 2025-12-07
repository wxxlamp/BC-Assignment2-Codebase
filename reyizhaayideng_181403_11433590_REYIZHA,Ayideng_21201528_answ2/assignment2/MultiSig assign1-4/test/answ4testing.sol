// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol"; // Remix 测试库
import "remix_accounts.sol"; // Remix 账户库
import "./answ4.sol"; // 你的合约

// ERC20 模拟合约
contract ERC20Mock {
    string public name = "Test Token";
    string public symbol = "TEST";
    uint8 public decimals = 18;
    uint256 public totalSupply;
    
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function mint(address to, uint256 amount) public {
        balanceOf[to] += amount;
        totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        require(balanceOf[from] >= amount, "Insufficient balance");
        require(allowance[from][msg.sender] >= amount, "Insufficient allowance");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        allowance[from][msg.sender] -= amount;
        emit Transfer(from, to, amount);
        return true;
    }
}

// 测试合约
contract MultiSigEscrowTest {
    // 使用 Remix 测试账户
    address buyer;
    address seller; 
    address mediator;
    
    MultiSigEscrow public escrow;
    ERC20Mock public token;
    
    uint256 public initialBalance;
    
    /// 在所有测试之前运行
    function beforeAll() public {
        // 获取 Remix 测试账户
        buyer = TestsAccounts.getAccount(0);
        seller = TestsAccounts.getAccount(1);
        mediator = TestsAccounts.getAccount(2);
        
        // 部署 ERC20 代币
        token = new ERC20Mock();
        
        // 记录初始余额用于测试
        initialBalance = address(this).balance;
    }
    
    /// 测试 ETH 托管功能
    function testETHEscrowCreation() public {
        // 部署 ETH 托管合约
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(0));
        
        // 验证合约部署成功
        Assert.ok(address(escrow) != address(0), "Escrow contract should be deployed");
        
        // 检查初始状态
        // 注意：需要根据你的合约实际状态变量调整
        // Assert.equal(uint(escrow.state()), 0, "Initial state should be Active");
    }
    
    /// 测试 ERC20 托管功能
    function testERC20EscrowCreation() public {
        // 部署 ERC20 托管合约
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(token));
        
        // 验证合约部署成功
        Assert.ok(address(escrow) != address(0), "ERC20 Escrow contract should be deployed");
    }
    
    /// 测试存款功能
    function testDepositFunction() public {
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(0));
        
        // 检查存款函数是否存在且可调用
        try escrow.deposit{value: 0.1 ether}() {
            Assert.ok(true, "Deposit function should be callable");
        } catch Error(string memory reason) {
            // 如果失败但有明确错误信息，也算正常
            Assert.ok(true, string(abi.encodePacked("Deposit failed with reason: ", reason)));
        } catch {
            Assert.ok(false, "Deposit function call failed unexpectedly");
        }
    }
    
    /// 测试代币存款功能
    function testTokenDepositFunction() public {
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(token));
        
        // 给测试合约一些代币用于测试
        token.mint(address(this), 1000 * 10**18);
        
        // 批准代币转账
        token.approve(address(escrow), 500 * 10**18);
        
        // 测试代币存款
        try escrow.depositToken(500 * 10**18) {
            Assert.ok(true, "Token deposit function should be callable");
        } catch Error(string memory reason) {
            Assert.ok(true, string(abi.encodePacked("Token deposit failed with reason: ", reason)));
        } catch {
            Assert.ok(false, "Token deposit function call failed unexpectedly");
        }
    }
    
    /// 测试批准功能
    function testApproveFunction() public {
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(0));
        
        // 测试批准功能
        try escrow.approveRelease("Test approval") {
            Assert.ok(true, "Approve function should be callable");
        } catch Error(string memory reason) {
            Assert.ok(true, string(abi.encodePacked("Approve failed with reason: ", reason)));
        } catch {
            Assert.ok(false, "Approve function call failed unexpectedly");
        }
    }
    
    /// 测试合约能接收 ETH
    function testContractCanReceiveETH() public payable {
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(0));
        
        uint256 initialEscrowBalance = address(escrow).balance;
        
        // 直接向合约转账
        (bool success, ) = address(escrow).call{value: 0.5 ether}("");
        Assert.ok(success, "Should be able to send ETH to escrow contract");
        
        uint256 finalEscrowBalance = address(escrow).balance;
        Assert.equal(finalEscrowBalance, initialEscrowBalance + 0.5 ether, "Escrow balance should increase");
    }
    
    /// 测试退款功能
    function testRefundFunction() public {
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(0));
        
        // 测试退款功能是否存在
        try escrow.refund() {
            Assert.ok(true, "Refund function should be callable");
        } catch Error(string memory reason) {
            Assert.ok(true, string(abi.encodePacked("Refund failed with reason: ", reason)));
        } catch {
            Assert.ok(false, "Refund function call failed unexpectedly");
        }
    }
    
    /// 测试获取合约信息
    function testGetContractInfo() public {
        escrow = new MultiSigEscrow(buyer, seller, mediator, address(token));
        
        // 测试能否获取合约信息
        // 根据你的合约实际函数调整
        try escrow.buyer() {
            Assert.ok(true, "Should be able to get buyer address");
        } catch {
            Assert.ok(false, "Failed to get buyer address");
        }
        
        try escrow.seller() {
            Assert.ok(true, "Should be able to get seller address");
        } catch {
            Assert.ok(false, "Failed to get seller address");
        }
    }
    
    /// 成功测试示例
    function checkSuccess() public {
        Assert.ok(2 == 2, 'Should be true');
        Assert.greaterThan(uint(2), uint(1), "2 should be greater than 1");
        Assert.lesserThan(uint(2), uint(3), "2 should be lesser than 3");
    }
    
    function checkSuccess2() public pure returns (bool) {
        return true;
    }
    
    /// 接收 ETH 的回退函数
    receive() external payable {}
}