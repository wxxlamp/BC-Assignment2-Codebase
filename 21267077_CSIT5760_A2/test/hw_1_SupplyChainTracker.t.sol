// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.21; 

import {SupplyChainTracker} from "../src/hw_1_SupplyChainTracker.sol";
import {Test} from "forge-std/Test.sol";

contract SupplyChainTrackerTest is Test {
    SupplyChainTracker tracker;
    address acc0; // manufacturer
    address acc1; // distributor
    address acc2; // retailer
    address acc3; // outsider

    function setUp() public {
        acc0 = address(0x1);
        acc1 = address(0x2);
        acc2 = address(0x3);
        acc3 = address(0x4);

        tracker = new SupplyChainTracker(acc0, acc1, acc2);
    }

    function test_InitialRoles() public view {
        require(tracker.getManufacturer() == acc0, "Invalid manufacturer");
        require(tracker.getDistributor() == acc1, "Invalid distributor");
        require(tracker.getRetailer() == acc2, "Invalid retailer");

        string[] memory hist = tracker.getHistory();
        require(hist.length == 0, "History should be empty initially");
    }

    function test_ManufacturerUpdate() public {
        vm.prank(acc0);
        tracker.updateStatus("Packaged");

        string[] memory hist = tracker.getHistory();
        require(hist.length == 1, "History length should be 1");
        require(
            keccak256(bytes(hist[0])) == keccak256(bytes("Packaged")),
            "History should keep status"
        );
        require(tracker.getRewardBalance(acc0) == 1, "Manufacturer reward balance should be 1");
    }

    function test_DistributorUpdate() public {
        vm.prank(acc1);
        tracker.updateStatus("Dispatched");

        string[] memory hist = tracker.getHistory();
        require(
            keccak256(bytes(hist[hist.length - 1])) == keccak256(bytes("Dispatched")),
            "Last record should be Dispatched"
        );
        require(tracker.getRewardBalance(acc1) == 1, "Distributor reward balance should be 1");
    }

    function test_RetailerUpdate() public {
        vm.prank(acc2);
        tracker.updateStatus("Delivered");

        string[] memory hist = tracker.getHistory();
        require(
            keccak256(bytes(hist[hist.length - 1])) == keccak256(bytes("Delivered")),
            "Last record should be Delivered"
        );
        require(tracker.getRewardBalance(acc2) == 1, "Retailer reward balance should be 1");
    }

    function test_MultipleUpdatesAndRewards() public {
        require(tracker.getRewardBalance(acc0) == 0, "Manufacturer reward balance should be 1");
        vm.startPrank(acc0);
        tracker.updateStatus("Dispatched");
        tracker.updateStatus("Delivered");
        vm.stopPrank();

        require(tracker.getRewardBalance(acc0) == 2, "Manufacturer reward balance should be 3");

        string[] memory hist = tracker.getHistory();
        require(hist.length == 2, "History length should be 5");
    }

    function test_EmptyHistoryNewContract() public {
        SupplyChainTracker newTracker = new SupplyChainTracker(acc0, acc1, acc2);
        string[] memory hist = newTracker.getHistory();
        require(hist.length == 0, "New contract history should be empty");
    }
    function test_FullLifecycle() public {
        // Step 1: Manufacturer updates status
        vm.prank(acc0);
        tracker.updateStatus("Packaged");

        // Step 2: Distributor updates status
        vm.prank(acc1);
        tracker.updateStatus("Dispatched");

        // Step 3: Retailer updates status
        vm.prank(acc2);
        tracker.updateStatus("Delivered");

        // 
        string[] memory hist = tracker.getHistory();
        require(hist.length == 3, "History length should be 3");

        // 
        require(tracker.getRewardBalance(acc0) == 1, "Manufacturer reward should be 1");
        require(tracker.getRewardBalance(acc1) == 1, "Distributor reward should be 1");
        require(tracker.getRewardBalance(acc2) == 1, "Retailer reward should be 1");
        require(
            keccak256(bytes(hist[0])) == keccak256(bytes("Packaged")),
            "First record should be Packaged"
        );
        require(
            keccak256(bytes(hist[1])) == keccak256(bytes("Dispatched")),
            "Second record should be Dispatched"
        );
        require(
            keccak256(bytes(hist[2])) == keccak256(bytes("Delivered")),
            "Third record should be Delivered"
        );
    }

    function test_UnauthorizedUpdateFails() public {
        address outsider = address(0x4);
        vm.prank(outsider);
        vm.expectRevert("Not authorized");
        tracker.updateStatus("FakeUpdate");
    }
}
