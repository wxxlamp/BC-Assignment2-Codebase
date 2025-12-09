// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title SupplyChainTracker
 * @notice A blockchain-based supply chain tracking system with token-based incentives
 * @dev Tracks product journey from manufacturer to consumer with role-based updates
 */
contract SupplyChainTracker {
    // State variables
    address public immutable MANUFACTURER;
    address public immutable DISTRIBUTOR;
    address public immutable RETAILER;

    string[] private history;
    mapping(address => uint256) private rewardBalances;

    uint256 public constant REWARD_AMOUNT = 10;

    // Events
    event StatusUpdated(address indexed updater, string status, uint256 timestamp, uint256 rewardAwarded);

    // Custom errors for gas efficiency
    error UnauthorizedCaller();
    error EmptyStatus();

    /**
     * @notice Initializes the contract with three authorized addresses
     * @param _manufacturer Address of the manufacturer
     * @param _distributor Address of the distributor
     * @param _retailer Address of the retailer
     */
    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(_manufacturer != address(0), "Invalid manufacturer address");
        require(_distributor != address(0), "Invalid distributor address");
        require(_retailer != address(0), "Invalid retailer address");

        MANUFACTURER = _manufacturer;
        DISTRIBUTOR = _distributor;
        RETAILER = _retailer;
    }

    /**
     * @notice Modifier to restrict function access to authorized roles only
     */
    modifier onlyAuthorized() {
        _onlyAuthorized();
        _;
    }

    /**
     * @notice Internal function to check if the caller is authorized
     */
    function _onlyAuthorized() private view {
        if (msg.sender != MANUFACTURER && msg.sender != DISTRIBUTOR && msg.sender != RETAILER) {
            revert UnauthorizedCaller();
        }
    }

    /**
     * @notice Appends a new status entry and awards reward tokens to the caller
     * @param newStatus The status update string (e.g., "Packaged", "Dispatched")
     * @dev Only authorized roles can call this function
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        if (bytes(newStatus).length == 0) {
            revert EmptyStatus();
        }

        history.push(newStatus);
        rewardBalances[msg.sender] += REWARD_AMOUNT;

        emit StatusUpdated(msg.sender, newStatus, block.timestamp, REWARD_AMOUNT);
    }

    /**
     * @notice Returns the full product tracking history
     * @return Array of all status updates in chronological order
     */
    function getHistory() external view returns (string[] memory) {
        return history;
    }

    /**
     * @notice Returns the total reward balance for a given participant
     * @param participant The address to query
     * @return The total reward points accumulated by the participant
     */
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalances[participant];
    }

    /**
     * @notice Returns the current number of status updates
     * @return The length of the history array
     */
    function getHistoryLength() external view returns (uint256) {
        return history.length;
    }

    /**
     * @notice Checks if an address is authorized
     * @param account The address to check
     * @return True if the address is authorized, false otherwise
     */
    function isAuthorized(address account) external view returns (bool) {
        return account == MANUFACTURER || account == DISTRIBUTOR || account == RETAILER;
    }
}
