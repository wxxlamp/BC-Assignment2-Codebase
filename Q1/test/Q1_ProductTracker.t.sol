// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.4.22 <0.9.0;

import "../contracts/Q1_ProductTracker.sol";

contract testSuite {
    address manufacturer;
    address distributor;
    address retailer;
    // ProductRecord pr;

    function setUp() public {
        manufacturer = address(1);
        distributor = address(2);
        retailer = address(3);
    }

    function testUpdateState() public {
        ProductRecord pr = set_pr(address(this), distributor, retailer);
        pr.updateStatus("Packaged");
        pr.updateStatus("Dispatched");
        pr.updateStatus("Delivered");

        try pr.updateStatus("hgfhyfuyf") {
            require(false, "Invalid state string");
        } catch (bytes memory) {
            require(true, "");
        }
    }

    function testGetHistory() public {
        ProductRecord pr = set_pr(address(this), distributor, retailer);
        pr.updateStatus("Packaged");
        pr.updateStatus("Dispatched");
        pr.updateStatus("Delivered");

        string[] memory history = pr.getHistory();
        require(
            keccak256(abi.encodePacked(history[0])) ==
                keccak256(abi.encodePacked("Packaged")),
            "First status should be Packaged"
        );
        require(
            keccak256(abi.encodePacked(history[1])) ==
                keccak256(abi.encodePacked("Dispatched")),
            "Second status should be Dispatched"
        );
        require(
            keccak256(abi.encodePacked(history[2])) ==
                keccak256(abi.encodePacked("Delivered")),
            "Third status should be Delivered"
        );
    }

    function testGetRewardBalance() public {
        ProductRecord pr = set_pr(address(this), distributor, retailer);
        pr.updateStatus("Packaged");
        pr.updateStatus("Dispatched");
        pr.updateStatus("Delivered");

        uint256 balance = pr.getRewardBalance(address(this));
        require(balance == 3, "Reward balance should be 3");
    }

    function testDisallow0Address() public {
        // previously does not check for zero address, now should revert
        try new ProductRecord(address(0), distributor, retailer) returns (
            ProductRecord
        ) {
            require(false, "Should not allow zero address for manufacturer");
        } catch (bytes memory) {
            require(true, "");
        }
        try new ProductRecord(manufacturer, address(0), retailer) returns (
            ProductRecord
        ) {
            require(false, "Should not allow zero address for distributor");
        } catch (bytes memory) {
            require(true, "");
        }
        try new ProductRecord(manufacturer, distributor, address(0)) returns (
            ProductRecord
        ) {
            require(false, "Should not allow zero address for retailer");
        } catch (bytes memory) {
            require(true, "");
        }
    }

    function set_pr(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) private returns (ProductRecord) {
        return new ProductRecord(_manufacturer, _distributor, _retailer);
    }
}
