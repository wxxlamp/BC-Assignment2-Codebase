// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title SupplyChainTracker with Token Incentives
 * @dev Only authorized roles (manufacturer, distributor, retailer) can update product status; fixed rewards for valid updates
 */
contract SupplyChainTracker {
    // Authorized roles (immutable)
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;
    
    // Product status history (append-only)
    string[] private _history;
    
    // Reward balances for participants
    mapping(address => uint256) private _rewardBalance;
    
    // Fixed reward per valid update
    uint256 public constant REWARD_PER_UPDATE = 10;
    
    // Events for off-chain tracking
    event StatusUpdated(address indexed updater, string newStatus, uint256 timestamp);
    event RewardCredited(address indexed recipient, uint256 rewardAmount);
    
    // Restrict to authorized roles only
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer,
            "Only authorized roles can update"
        );
        _;
    }
    
    /**
     * @param _manufacturer Manufacturer address
     * @param _distributor Distributor address
     * @param _retailer Retailer address
     */
    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0) && _distributor != address(0) && _retailer != address(0), "Zero address invalid");
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }
    
    /**
     * Append new status and grant reward (authorized roles only)
     * @param newStatus New product status (e.g., "Produced", "Shipped")
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "Status cannot be empty");
        
        _history.push(newStatus);
        _rewardBalance[msg.sender] += REWARD_PER_UPDATE;
        
        emit StatusUpdated(msg.sender, newStatus, block.timestamp);
        emit RewardCredited(msg.sender, REWARD_PER_UPDATE);
    }
    
    // Return complete status history
    function getHistory() external view returns (string[] memory) {
        return _history;
    }
    
    // Return reward balance of a participant
    function getRewardBalance(address participant) external view returns (uint256) {
        return _rewardBalance[participant];
    }
}