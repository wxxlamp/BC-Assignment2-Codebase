// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../contracts/que1.sol"; // 修改路径为你的合约位置

contract SupplyChainTrackerTest {
    SupplyChainTracker tracker;
    address manufacturer = address(this); // 用测试合约本身模拟 manufacturer
    address distributor = address(0x2);
    address retailer = address(0x3);

    // 在所有测试前运行一次
    function beforeAll() public {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    // --- 单元测试 ---

    function testConstructorRoles()view public {
        require(tracker.manufacturer() == manufacturer, "Manufacturer mismatch");
        require(tracker.distributor() == distributor, "Distributor mismatch");
        require(tracker.retailer() == retailer, "Retailer mismatch");
    }

    function testUpdateStatusByManufacturer() public {
        tracker.updateStatus("Packaged");
        string[] memory history = tracker.getHistory();
        require(history.length == 1, "History length mismatch");
        require(
            keccak256(bytes(history[0])) == keccak256(bytes("Packaged")),
            "History mismatch"
        );
        require(tracker.getRewardBalance(manufacturer) == 10, "Reward mismatch");
    }

    function testFailEmptyStatus() public {
        // 这里会 revert，Remix 会自动识别为失败测试
        tracker.updateStatus("");
    }

    // --- 集成测试 ---

    function testMultipleUpdatesAccumulateRewards() public {
        tracker.updateStatus("Delivered");
        tracker.updateStatus("Received");

        uint256 balance = tracker.getRewardBalance(manufacturer);
        require(balance >= 20, "Reward accumulation failed");

        string[] memory history = tracker.getHistory();
        require(history.length >= 2, "History length mismatch");
        require(
            keccak256(bytes(history[0])) == keccak256(bytes("Delivered")),
            "First history mismatch"
        );
        require(
            keccak256(bytes(history[1])) == keccak256(bytes("Received")),
            "Second history mismatch"
        );
    }
}
