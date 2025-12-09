// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../contracts/Q1/SupplyChainTracker.sol";

contract RoleCaller {
    function updateStatus(address target, string calldata status) external {
        SupplyChainTracker(target).updateStatus(status);
    }
}
