// test/SupplyChainTracker.t.sol
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SupplyChainTracker.sol"; 

contract SupplyChainTrackerTest is Test {
    SupplyChainTracker tracker;

    address manufacturer = address(0x1);
    address distributor = address(0x2);
    address retailer = address(0x3);
    address hacker = address(0xbad); 

    // --- 1. Setup ---
    function setUp() public {
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    // --- 2. Deployment Tests---
    function testInitialState() public {
        string[] memory history = tracker.getHistory();
        assertEq(history.length, 1);
        assertEq(history[0], "Created");

        assertEq(tracker.manufacturer(), manufacturer);
    }

    function testDeployFailZeroAddress() public {
        vm.expectRevert("zero-address");
        new SupplyChainTracker(address(0), distributor, retailer);
    }

    // --- 3. Authorization Tests ---
    function testAuthorizedUpdate() public {
        // Authorized
        vm.prank(manufacturer); 
        tracker.updateStatus("Manufactured");

        string[] memory history = tracker.getHistory();
        assertEq(history.length, 2);
        assertEq(history[1], "Manufactured");
    }

    function testUnauthorizedRevert() public {
        // Unauthorized
        vm.prank(hacker);

        vm.expectRevert("SupplyChain: unauthorized");
        tracker.updateStatus("Hacked");
    }

    // --- 4. Logic & Integration Tests ---
    function testRewardSystem() public {
        vm.prank(manufacturer);
        tracker.updateStatus("Step1");
        vm.prank(distributor);
        tracker.updateStatus("Step2");

        assertEq(tracker.getRewardBalance(manufacturer), 1);
        assertEq(tracker.getRewardBalance(distributor), 1);
        assertEq(tracker.getRewardBalance(retailer), 0);
    }

    // --- 5. Input Validation Tests ---
    function testCannotUpdateEmptyString() public {
        vm.prank(manufacturer);
        vm.expectRevert("empty status");
        tracker.updateStatus("");
    }

    function testCannotUpdateLongString() public {
        string memory longStr = new string(257);
        
        vm.prank(manufacturer);
        vm.expectRevert("status too long");
        tracker.updateStatus(longStr);
    }

    // --- 6. Fuzzing Test ---
    function testFuzzUpdateStatus(string calldata randomStatus) public {

        vm.assume(bytes(randomStatus).length > 0);
        vm.assume(bytes(randomStatus).length <= 256);

        vm.prank(retailer);
        tracker.updateStatus(randomStatus);

        string[] memory history = tracker.getHistory();
        assertEq(history[history.length - 1], randomStatus);
    }
}