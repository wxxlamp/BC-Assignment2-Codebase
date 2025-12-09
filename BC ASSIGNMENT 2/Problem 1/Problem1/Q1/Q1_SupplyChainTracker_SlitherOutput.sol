// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19; // Upgraded to more stable version

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
}

contract SupplyChainTracker {
    IERC20 public immutable token;
    uint256 public constant REWARD_AMOUNT = 10 * 10**18; // 10 tokens
    
    struct StatusUpdate {
        string status;
        address updater;
        uint256 timestamp;
    }
    
    StatusUpdate[] public statusUpdates;
    mapping(address => bool) public hasUpdatedStatus;
    mapping(address => bool) public hasReceivedReward;
    
    event StatusUpdated(string status, address indexed updater);
    event RewardGranted(address indexed recipient, uint256 amount);
    
    constructor(address _token) {
        token = IERC20(_token);
    }
    
    function updateStatus(string memory newStatus) external {
        require(bytes(newStatus).length > 0, "Status cannot be empty");
        
        // Checks
        require(!hasUpdatedStatus[msg.sender], "Already updated status");
        require(!hasReceivedReward[msg.sender], "Already received reward");
        
        // Effects - update state first
        hasUpdatedStatus[msg.sender] = true;
        hasReceivedReward[msg.sender] = true;
        statusUpdates.push(StatusUpdate(newStatus, msg.sender, block.timestamp));
        
        // Emit events
        emit StatusUpdated(newStatus, msg.sender);
        emit RewardGranted(msg.sender, REWARD_AMOUNT);
        
        // Interactions - external call last with return value check
        bool success = token.transfer(msg.sender, REWARD_AMOUNT);
        require(success, "Token transfer failed");
    }
    
    function getStatusUpdateCount() external view returns (uint256) {
        return statusUpdates.length;
    }
    
    function getStatusUpdate(uint256 index) external view returns (string memory, address, uint256) {
        require(index < statusUpdates.length, "Index out of bounds");
        StatusUpdate memory update = statusUpdates[index];
        return (update.status, update.updater, update.timestamp);
    }
}