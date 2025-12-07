// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract DecentralizedSupplyChainTracker {
    address public immutable MANUFACTURER;
    address public immutable DISTRIBUTOR;
    address public immutable RETAILER;

    string[] private history;
    mapping(address => uint256) private balances;

    error DuplicateAddress();
    error InvalidCaller();
    error Unauthorized();

    event UpdateStatus(address indexed contributor, string status);

    constructor(address _manufacturer, address _distributor, address _retailer) {
        if (
            _manufacturer == _distributor ||
            _manufacturer == _retailer ||
            _distributor == _retailer
        ) {
            revert DuplicateAddress();
        }

        MANUFACTURER = _manufacturer;
        DISTRIBUTOR   = _distributor;
        RETAILER     = _retailer;
    }

    function updateStatus(string memory newStatus) external {
        if (msg.sender != MANUFACTURER && 
            msg.sender != DISTRIBUTOR && 
            msg.sender != RETAILER) {
            revert InvalidCaller();
        }

        history.push(newStatus);
        unchecked { balances[msg.sender] += 1; }
        emit UpdateStatus(msg.sender, newStatus);
    }

    function getHistory() external view returns (string[] memory) {
        return history;
    }

    function getRewardBalance(address participant) external view returns (uint256) {
        if (msg.sender != MANUFACTURER && 
            msg.sender != DISTRIBUTOR && 
            msg.sender != RETAILER) {
            revert Unauthorized();
        }
        return balances[participant];
    }
}