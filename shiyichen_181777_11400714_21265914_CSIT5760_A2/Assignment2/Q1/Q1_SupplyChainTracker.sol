// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30; 
// FIX (Slither): Avoid ^0.8.20 due to known severe compiler bugs.

import "./IERC20.sol";

contract SupplyChainTracker {
    // FIX (Slither): These variables are set only once in the constructor → mark as immutable.
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    IERC20 public token;
    string[] private history;

    event StatusUpdated(address indexed updater, string newStatus, uint256 index);

    // Simple reentrancy guard (Slither reports a reentrancy pattern in updateStatus)
    bool private locked;

    modifier nonReentrant() {
        require(!locked, "ReentrancyGuard: reentrant call");
        locked = true;
        _;
        locked = false;
    }

    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer,
        address _token
    ) {
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
        token = IERC20(_token);
    }

    function updateStatus(string memory newStatus) public nonReentrant {
        require(
            msg.sender == manufacturer ||
            msg.sender == distributor ||
            msg.sender == retailer,
            "Not authorized role"
        );

        // Effects: update internal state before external interactions.
        history.push(newStatus);

        // FIX (Your test + Slither): check the return value of ERC20.transfer.
        bool ok = token.transfer(msg.sender, 1);
        require(ok, "Token transfer failed");

        // Event emission (safe; will be reverted if above transfer fails)
        emit StatusUpdated(msg.sender, newStatus, history.length - 1);
    }

    function getHistory() external view returns (string[] memory) {
        return history;
    }
}
