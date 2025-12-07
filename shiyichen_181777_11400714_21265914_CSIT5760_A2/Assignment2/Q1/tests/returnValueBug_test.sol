// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";

import "../Q1_SupplyChainTracker.sol";
import "../BadERC20.sol";

/// Inherit the contract under test: enables #sender to work
contract ReturnValueBugTest is SupplyChainTracker {
BadERC20 public bad;

    constructor()
        SupplyChainTracker(
            // manufacturer is directly set to this contract
            address(this),
            // distributor
            TestsAccounts.getAccount(2),
            // retailer
            TestsAccounts.getAccount(3),
            // create a bad token and give this contract a balance of 1000 (no mint needed)
            address(bad = new BadERC20(address(this), 1000))
        )
    {
        // Nothing else needed in constructor
    }

    /// Test: when token.transfer returns false, updateStatus should revert
    function testRewardTransferFailureReverts() public {
        // Call updateStatus(string) via low-level call
        // For this external call:
        //   msg.sender = address(this), which equals manufacturer (valid)
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("updateStatus(string)", "Test Reward Failure")
        );

        // Since BadERC20.transfer returns false,
        // the require(token.transfer(...)) in SupplyChainTracker will trigger revert,
        // therefore ok should be false
        Assert.ok(!ok, "updateStatus should revert when token transfer fails");
    }
}
