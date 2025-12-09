// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title SupplyChainTracker
 * @dev Tracks product journey with token incentives for authorized participants
 */
contract SupplyChainTracker {
    // State variables
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    // Tracking data
    string[] private statusHistory;
    mapping(address => uint256) public rewardBalances;

    // Constants
    uint256 public constant REWARD_PER_UPDATE = 10;

    // Events
    event StatusUpdated(
        address indexed participant,
        string newStatus,
        uint256 rewardEarned
    );
    event RewardClaimed(address indexed participant, uint256 amount);

    // Modifiers
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer ||
                msg.sender == distributor ||
                msg.sender == retailer,
            "Only authorized roles can submit new status records!!"
        );
        _;
    }

    /**
     * @dev Initialize contract with authorized addresses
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

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;

        // Initial status
        statusHistory.push("Contract deployed - Supply chain initialized");
    }

    /**
     * @dev Appends a status entry and updates the caller's reward balance
     * @param newStatus The new status to record
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "Status cannot be empty");

        // Get role name
        string memory roleName = _getRoleName(msg.sender);

        // Create status with role prefix
        string memory enhancedStatus = string(
            abi.encodePacked("[", roleName, "] ", newStatus)
        );

        // Add to history
        statusHistory.push(enhancedStatus);

        // Reward participant
        rewardBalances[msg.sender] += REWARD_PER_UPDATE;

        // Emit event
        emit StatusUpdated(msg.sender, newStatus, REWARD_PER_UPDATE);
    }

    /**
     * @dev Internal helper to get role name from address
     */
    function _getRoleName(
        address participant
    ) private view returns (string memory) {
        if (participant == manufacturer) return "MANUFACTURER";
        if (participant == distributor) return "DISTRIBUTOR";
        if (participant == retailer) return "RETAILER";
        return "AUTHORIZED";
    }

    /**
     * @dev Get complete status history
     * @return Array of all status entries
     */
    function getHistory() external view returns (string[] memory) {
        return statusHistory;
    }

    /**
     * @dev Get reward balance for a participant
     * @param participant Address to check balance for
     * @return Current reward balance
     */
    function getRewardBalance(
        address participant
    ) external view returns (uint256) {
        return rewardBalances[participant];
    }

    /**
     * @dev Get contract information
     * @return All authorized addresses
     */
    function getParticipants()
        external
        view
        returns (address, address, address)
    {
        return (manufacturer, distributor, retailer);
    }
}
