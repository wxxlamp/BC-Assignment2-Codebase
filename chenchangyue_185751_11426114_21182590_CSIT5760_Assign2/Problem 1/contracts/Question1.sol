// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract SupplyChainTracker {
    // Authorized roles
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    // Product status history (append-only)
    string[] private history;

    // Reward balances for participants
    mapping(address => uint256) private rewardBalances;

    // Fixed reward per update
    uint256 public constant REWARD_PER_UPDATE = 10;

    // Event for status updates
    event StatusUpdated(address indexed updater, string newStatus);

    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(_manufacturer != address(0), "Invalid manufacturer address");
        require(_distributor != address(0), "Invalid distributor address");
        require(_retailer != address(0), "Invalid retailer address");
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    // Update status, restricted to authorized roles
    function updateStatus(string memory newStatus) external {
        require(bytes(newStatus).length > 0, "Status cannot be empty");
        require(
            msg.sender == manufacturer ||
            msg.sender == distributor ||
            msg.sender == retailer,
            "Unauthorized role"
        );

        history.push(newStatus);
        rewardBalances[msg.sender] += REWARD_PER_UPDATE;

        emit StatusUpdated(msg.sender, newStatus);
    }

    // Get full history
    function getHistory() external view returns (string[] memory) {
        return history;
    }

    // Get reward balance for a participant
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalances[participant];
    }
}