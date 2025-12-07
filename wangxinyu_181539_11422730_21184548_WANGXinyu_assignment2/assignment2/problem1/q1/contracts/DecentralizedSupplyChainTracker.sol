// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title DecentralizedSupplyChainTracker
 * @dev Tracks product journey from origin to consumer with token incentives.
 *      Only authorized roles (manufacturer, distributor, retailer) can update status.
 *      Each valid update earns a fixed reward token.
 */
contract DecentralizedSupplyChainTracker {
    // =============
    // Event Emission: Every status update triggers an on-chain event for auditing via block explorers.
    // =============

    /**
     * @dev Emitted when a new status is recorded.(Only be emitted in func. updateStatus)
     * @param updater Address of the participant who updated the status. (manufacturer/distributor/retailer)
     * @param timestamp Unix timestamp of the update.
     * @param newStatus The new status string added to the history.
     */
    event StatusUpdated(address indexed updater, uint256 timestamp, string newStatus);

    /**
     * @dev Emitted when a reward is granted.
     * @param participant Address of the rewarded participant. (manufacturer/distributor/retailer)
     * @param amount Reward amount (in fixed tokens).
     */
    event RewardGranted(address indexed participant, uint256 amount);

    // =============
    // State immutable Variables
    // =============

    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    // Append-only list of product statuses
    string[] private statusHistory;

    // Note: Using string for status to allow flexibility (Authotized user could freely updated status not only “Packaged,” “Dispatched,” “Delivered”).
    // In a production system with fixed workflow, an enum would be preferred for safety.

//     enum ProductStatus {
//     None,          // Initial status
//     Packaged,
//     Dispatched,
//     Delivered,
//     Lost,
//     .......
//          }

//     ProductStatus[] private statusHistory;
//     ........



    // Reward balance per participant address
    mapping(address => uint256) public rewardBalances;

    // Fixed reward amount per valid update (in "tokens" - just an accounting unit)
    uint256 private constant REWARD_PER_UPDATE = 100;

    // =============
    // Modifiers
    // =============

    /**
     * @dev Restricts function access to authorized roles only.
     */
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || 
            msg.sender == distributor || 
            msg.sender == retailer,
            "DecentralizedSupplyChainTracker: Caller is not authorized"
        );
        _;
    }

    // =============
    // Constructor
    // =============

    /**
     * @dev Initializes the contract with three authorized participant addresses.
     * @param _manufacturer Address of the manufacturer.
     * @param _distributor Address of the distributor.
     * @param _retailer Address of the retailer.
     */
    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(_manufacturer != address(0), "Manufacturer address cannot be zero");
        require(_distributor != address(0), "Distributor address cannot be zero");
        require(_retailer != address(0), "Retailer address cannot be zero");
        require(_manufacturer != _distributor && _manufacturer != _retailer && _distributor != _retailer, 
                "All participant addresses must be distinct");

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    // =============
    // External Functions
    // =============

    /**
     * @dev Appends a new status to the product history and rewards the caller.
     * @param newStatus The new status string (e.g., "Packaged", "Dispatched").
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "Status cannot be empty");

        // Append to history
        statusHistory.push(newStatus);

        // Credit reward
        rewardBalances[msg.sender] += REWARD_PER_UPDATE;

        // Emit events
        emit StatusUpdated(msg.sender, block.timestamp, newStatus);
        emit RewardGranted(msg.sender, REWARD_PER_UPDATE);
    }

    /**
     * @dev Returns the full product tracking history.
     * @return Array of status strings in chronological order.
     */
    function getHistory() external view returns (string[] memory) {
        return statusHistory;
    }

    /**
     * @dev Returns the total reward balance for a given participant.
     * @param participant Address of the participant.
     * @return Total accumulated reward tokens.
     */
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalances[participant];
    }

    // =============
    // Optional: Read-only helper for gas efficiency
    // =============

    /**
     * @dev Returns the number of status updates recorded.
     * @return Length of the status history.
     */
    function getHistoryLength() external view returns (uint256) {
        return statusHistory.length;
    }
    

}