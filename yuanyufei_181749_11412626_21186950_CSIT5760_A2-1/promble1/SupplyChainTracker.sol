// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract SupplyChainTracker {
    // Mapping for authorized roles
    mapping(address => bool) public isAuthorized;
    // Array to store status history
    string[] private history;
    // Mapping for reward balances
    mapping(address => uint256) public rewardBalance;
    // Fixed reward amount
    uint256 public constant REWARD_AMOUNT = 1e18;

    // Event emitted when status is updated
    event StatusUpdated(address indexed by, string status, uint256 timestamp);

    // Modifier: only authorized roles can call
    modifier onlyAuthorized() {
        require(isAuthorized[msg.sender], "Not authorized");
        _;
    }

    // Constructor: initialize authorized roles
    constructor(address manufacturer, address distributor, address retailer) {
        isAuthorized[manufacturer] = true;
        isAuthorized[distributor] = true;
        isAuthorized[retailer] = true;
    }

    // Update status: only authorized roles can call, append status, reward caller
    function updateStatus(string memory newStatus) external onlyAuthorized {
        history.push(newStatus);
        rewardBalance[msg.sender] += REWARD_AMOUNT;
        emit StatusUpdated(msg.sender, newStatus, block.timestamp);
    }

    // Get full history: returns array of status strings
    function getHistory() external view returns (string[] memory) {
        return history;
    }

    // Get reward balance: returns reward balance for given participant
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }
}