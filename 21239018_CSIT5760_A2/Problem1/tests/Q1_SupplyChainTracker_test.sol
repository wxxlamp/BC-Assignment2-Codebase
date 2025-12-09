// SPDX-License-Identifier: MIT
        
pragma solidity >=0.4.22 <0.9.0;

import "remix_tests.sol"; 
import "remix_accounts.sol";
import "../Q1_SupplyChainTracker_og.sol";

contract SupplyChainTrackerTestSuite {

    SupplyChainTracker tracker;
    address manufacturer;
    address distributor;
    address retailer;

    function beforeAll() public {
        manufacturer = TestsAccounts.getAccount(0);
        distributor = TestsAccounts.getAccount(1);
        retailer = TestsAccounts.getAccount(2);
        tracker = new SupplyChainTracker(manufacturer, distributor, retailer);
    }

    function testUnauthorizedCannotSetStatus() public {
        (bool success, ) = address(tracker).call(abi.encodeWithSignature("updateStatus(string)", "Packaged"));
        Assert.ok(!success, "Unauthorized should not update status");
    }

    function testManufacturerCannotSetWrongStatus() public {
        (bool success, ) = address(tracker).call(abi.encodeWithSignature("updateStatus(string)", "Delivered"));
        Assert.ok(!success, "Manufacturer cannot set 'Delivered'");
    }

    function testDistributorCannotSetWrongStatus() public {
        (bool success, ) = address(tracker).call(abi.encodeWithSignature("updateStatus(string)", "Packaged"));
        Assert.ok(!success, "Distributor cannot set 'Packaged'");
    }

    function testRetailerCannotSetWrongStatus() public {
        (bool success, ) = address(tracker).call(abi.encodeWithSignature("updateStatus(string)", "Dispatched"));
        Assert.ok(!success, "Retailer cannot set 'Dispatched'");
    }

    /// Failed-then-fix
    function testZeroAddressVulnerability() public {
        // This test demonstrates the vulnerability - contract accepts zero addresses
        SupplyChainTracker vulnerableTracker = new SupplyChainTracker(
            address(0),
            distributor,
            retailer
        );
        
        Assert.equal(vulnerableTracker.manufacturer(), address(0), 
            "VULNERABILITY: Zero address accepted for manufacturer");
        
        SupplyChainTracker vulnerableTracker2 = new SupplyChainTracker(
            manufacturer,
            address(0),
            retailer
        );
        
        Assert.equal(vulnerableTracker2.distributor(), address(0),
            "VULNERABILITY: Zero address accepted for distributor");
    }
}
    