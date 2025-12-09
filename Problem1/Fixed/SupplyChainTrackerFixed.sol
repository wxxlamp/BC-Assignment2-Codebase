// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
contract SupplyChainTracker {
    // State Variables
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;
    
    // Product status history (append-only, tamper-proof)
    string[] private _statusHistory;
    
    // Reward balances: address → reward points
    mapping(address => uint256) private _rewardBalances;
    
    // Fixed reward: points earned per valid update
    uint256 public constant REWARD_PER_UPDATE = 100;
    // Events
    /**
     * @dev Emitted when product status is updated
     * @param updater Address of the updater
     * @param newStatus New status description
     * @param timestamp Update timestamp
     * @param rewardEarned Points earned from this update
     */
    event StatusUpdated(
        address indexed updater,
        string newStatus,
        uint256 timestamp,
        uint256 rewardEarned
    );
    // Modifiers
    /**
     * @dev Ensures the caller is an authorized role
     */
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer,
            "SupplyChain: Unauthorized role"
        );
        _;
    }
    // Constructor
    /**
     * @dev Initializes authorized roles
     * @param _manufacturer Address of the manufacturer
     * @param _distributor Address of the distributor
     * @param _retailer Address of the retailer
     */
    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0) && _distributor != address(0) && _retailer != address(0), "SupplyChain: Zero address invalid");
        require(
            _manufacturer != _distributor && _distributor != _retailer && _manufacturer != _retailer,
            "SupplyChain: Roles must be distinct"
        );
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }
    // Core Functions
    /**
     * @dev Submits a new product status (authorized roles only)
     * @param newStatus Description of the new status (e.g., "Packaged", "Dispatched", "Delivered")
     */
    function updateStatus(string calldata newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0 && bytes(newStatus).length <= 100, "SupplyChain: Invalid status length");
        require(isValidStatus(newStatus), "SupplyChain: Invalid characters in status"); // Add character verification (fix V5)
        
        // Append to status history (append-only to ensure immutability)
        _statusHistory.push(newStatus);
        
        // Distribute reward (gas optimization: unchecked to skip overflow check)
        unchecked {
            _rewardBalances[msg.sender] += REWARD_PER_UPDATE;
        }
        
        // Emit event
        emit StatusUpdated(
            msg.sender,
            newStatus,
            block.timestamp,
            REWARD_PER_UPDATE
        );
    }
    /**
     * @dev Internal function to verify status character set (fix V5)
     * @param status Status string to verify
     * @return True if all characters are valid (ASCII 0x20-0x7E)
     */
    function isValidStatus(string calldata status) private pure returns (bool) {
        bytes memory statusBytes = bytes(status);
        for (uint256 i = 0; i < statusBytes.length; i++) {
            uint8 charCode = uint8(statusBytes[i]);
            if (charCode < 0x20 || charCode > 0x7E) { // Only allow space (~)
                return false;
            }
        }
        return true;
    }
    // Query Functions
    /**
     * @dev Gets the complete product status history
     * @return Array of statuses in chronological order
     */
    function getHistory() external view returns (string[] memory) {
        return _statusHistory;
    }
    /**
     * @dev Queries the reward balance of a participant
     * @param participant Address of the participant
     * @return Accumulated reward points
     */
    function getRewardBalance(address participant) external view returns (uint256) {
        return _rewardBalances[participant];
    }
}