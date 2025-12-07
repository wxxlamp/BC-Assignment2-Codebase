// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.21; 

import {Test} from "forge-std/Test.sol";
import {EnergyCreditTradingPlatform} from "../src/hw_2_EnergyCreditTrading.sol";

/// @notice 恶意生产者合约，用于模拟重入攻击
contract MaliciousProducer {
    EnergyCreditTradingPlatform public platform;
    address public attacker;

    constructor(EnergyCreditTradingPlatform _platform) {
        platform = _platform;
        attacker = msg.sender;
    }

    // 恶意 receive 回调：在收到 ETH 时再次调用 buyCredits
    receive() external payable {
        if (address(platform).balance >= 1 ether) {
            platform.buyCredits{value: 1}(1); // 重入调用
        }
    }

    function attack() external payable {
        // 先注册自己为 producer 并 mint credits
        platform.registerProducer(address(this));
        platform.mintCredits(10);

        // 作为 buyer 调用 buyCredits，触发 receive 重入
        platform.buyCredits{value: msg.value}(5);
    }
}

contract ReentrancyTest is Test {
    EnergyCreditTradingPlatform public platform;
    MaliciousProducer public malicious;

    address admin = address(0x1);

    function setUp() public {
        vm.startPrank(admin);
        platform = new EnergyCreditTradingPlatform(1 ether); // price = 1 ETH
        vm.stopPrank();

        malicious = new MaliciousProducer(platform);
    }

    function test_ReentrancyAttack() public {
        vm.deal(address(malicious), 10 ether);

        // 预期：攻击过程中可能导致状态异常或资金被多次转移
        vm.expectRevert(); // 如果合约没有防护，会失败或被攻击
        malicious.attack{value: 5 ether}();
    }
}
