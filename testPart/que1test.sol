// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./que1.sol"; // 
contract SupplyChainTrackerTest {
    SupplyChainTracker tracker;
    address manufacturer = address(0x1);
    address distributor = address(0x2);
    address retailer = address(0x3);
    address outsider = address(0x4);

    // deploy contract
    constructor() {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    // --- 单元测试unit test ---

    function testConstructorInitializesRoles() view public {
        require(tracker.manufacturer() == manufacturer, "Manufacturer mismatch");
        require(tracker.distributor() == distributor, "Distributor mismatch");
        require(tracker.retailer() == retailer, "Retailer mismatch");
    }

    function testUpdateStatusByManufacturer() public {
        //  manufacturer call 
        (bool ok,) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "Packaged")
        );
        require(ok, "Manufacturer update failed");

        string[] memory history = tracker.getHistory();
        require(history.length == 1, "History length mismatch");
        require(
            keccak256(bytes(history[0])) == keccak256(bytes("Packaged")),
            "History content mismatch"
        );

        uint256 balance = tracker.getRewardBalance(manufacturer);
        require(balance == 10, "Reward balance mismatch");
    }

    function testUpdateStatusByDistributor() public {
        (bool ok,) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "Dispatched")
        );
        require(ok, "Distributor update failed");

        string[] memory history = tracker.getHistory();
        require(
            keccak256(bytes(history[0])) == keccak256(bytes("Dispatched")),
            "History mismatch"
        );

        uint256 balance = tracker.getRewardBalance(distributor);
        require(balance == 10, "Reward mismatch");
    }

    function testUpdateStatusByRetailer() public {
        (bool ok,) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "Delivered")
        );
        require(ok, "Retailer update failed");

        string[] memory history = tracker.getHistory();
        require(
            keccak256(bytes(history[0])) == keccak256(bytes("Delivered")),
            "History mismatch"
        );

        uint256 balance = tracker.getRewardBalance(retailer);
        require(balance == 10, "Reward mismatch");
    }

    function testUnauthorizedUpdateShouldFail() public {
        // outsider call,should fail
        (bool ok,) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "FakeUpdate")
        );
        require(!ok, "Unauthorized update should revert");
    }

    function testEmptyStatusShouldFail() public {
        (bool ok,) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "")
        );
        require(!ok, "Empty status should revert");
    }

    // --- integration test ---

    function testMultipleUpdatesAccumulateRewards() public {
        (bool ok1,) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "Delivered")
        );
        require(ok1, "First update failed");

        (bool ok2,) = address(tracker).call(
            abi.encodeWithSignature("updateStatus(string)", "Received")
        );
        require(ok2, "Second update failed");

        uint256 balance = tracker.getRewardBalance(retailer);
        require(balance == 20, "Reward accumulation failed");

        string[] memory history = tracker.getHistory();
        require(history.length == 2, "History length mismatch");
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
