// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


contract SupplyChainTracker {
    // --- State ---
    address public manufacturer;
    address public distributor;
    address public retailer;

    // Append-only product status history
    string[] private history;

    // Reward balances per participant
    mapping(address => uint256) private rewardBalance;

    // --- Events ---
    event StatusUpdated(address indexed contributor, string status, uint256 reward);

    // --- Constructor ---
    constructor(address _manufacturer, address _distributor, address _retailer) {
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    // --- Core function: update status ---
    function updateStatus(string memory newStatus) external {
        require(
            msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer,
            "Not authorized"
        );
        require(bytes(newStatus).length > 0, "Empty status");

        // Append status to history
        history.push(newStatus);

        // Fixed reward per update
        uint256 reward = 10; // example: 10 points
        rewardBalance[msg.sender] += reward;

        // Emit event for auditability
        emit StatusUpdated(msg.sender, newStatus, reward);
    }

    // --- Query full history ---
    function getHistory() external view returns (string[] memory) {
        return history;
    }

    // --- Query reward balance ---
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }
}

