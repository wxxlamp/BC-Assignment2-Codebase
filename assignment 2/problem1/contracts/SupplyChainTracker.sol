// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title SupplyChainTracker
 * @dev Decentralized supply chain tracking system with token incentives
 * @notice Tracks products from manufacturer to consumer with reward mechanism
 */
contract SupplyChainTracker {
    // State variables
    address public manufacturer;
    address public distributor;
    address public retailer;
    
    // Product tracking history (append-only)
    string[] private trackingRecords;
    
    // Reward balance for each participant
    mapping(address => uint256) private rewardPoints;
    
    // Fixed reward amount per update
    uint256 public constant REWARD_PER_UPDATE = 10;
    
    // Events for transparency and auditing
    event StatusUpdated(
        address indexed updater,
        string status,
        uint256 timestamp,
        uint256 rewardEarned
    );
    
    event RewardCredited(
        address indexed participant,
        uint256 amount,
        uint256 newBalance
    );
    
    /**
     * @dev Constructor initializes three authorized roles
     * @param _manufacturer Manufacturer address
     * @param _distributor Distributor address
     * @param _retailer Retailer address
     */
    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0), "Invalid manufacturer address");
        require(_distributor != address(0), "Invalid distributor address");
        require(_retailer != address(0), "Invalid retailer address");
        require(
            _manufacturer != _distributor && 
            _manufacturer != _retailer && 
            _distributor != _retailer,
            "Addresses must be unique"
        );
        
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }
    
    /**
     * @dev Modifier: Only authorized roles can access
     */
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || 
            msg.sender == distributor || 
            msg.sender == retailer,
            "Unauthorized: Only authorized roles can update"
        );
        _;
    }
    
    /**
     * @dev Update product status and reward contributor
     * @param newStatus New status to add to history
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "Status cannot be empty");
        require(bytes(newStatus).length <= 256, "Status too long");
        
        // Append status to history
        trackingRecords.push(newStatus);
        
        // Award reward to caller
        rewardPoints[msg.sender] += REWARD_PER_UPDATE;
        
        // Emit events for transparency
        emit StatusUpdated(
            msg.sender,
            newStatus,
            block.timestamp,
            REWARD_PER_UPDATE
        );
        
        emit RewardCredited(
            msg.sender,
            REWARD_PER_UPDATE,
            rewardPoints[msg.sender]
        );
    }
    
    /**
     * @dev Returns complete product tracking history
     * @return Array of all status updates in chronological order
     */
    function getHistory() external view returns (string[] memory) {
        return trackingRecords;
    }
    
    /**
     * @dev Returns reward balance for specific participant
     * @param participant Address of participant to query
     * @return Total reward points accumulated by participant
     */
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardPoints[participant];
    }
    
    /**
     * @dev Returns total number of recorded status updates
     * @return Number of status entries in history
     */
    function getHistoryLength() external view returns (uint256) {
        return trackingRecords.length;
    }
    
    /**
     * @dev Returns specific status entry by index
     * @param index Index of status entry to retrieve
     * @return Status string at specified index
     */
    function getStatusAtIndex(uint256 index) external view returns (string memory) {
        require(index < trackingRecords.length, "Index out of bounds");
        return trackingRecords[index];
    }
    
    /**
     * @dev Check if address is authorized participant
     * @param account Address to check
     * @return True if address is authorized, false otherwise
     */
    function isAuthorized(address account) external view returns (bool) {
        return (account == manufacturer || account == distributor || account == retailer);
    }
}
