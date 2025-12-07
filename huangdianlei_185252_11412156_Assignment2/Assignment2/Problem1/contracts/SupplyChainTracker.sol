// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * Tracks a single product's status history and rewards manufacturer, 
 * distributor and retailer for honest updates.
 *
 * System properties:
 *  - Only three authorised addresses can call updateStatus().
 *  - Status history is append-only (no function can modify or delete it).
 *  - Each successful update grants the caller a fixed amount of reward points.
 */
contract SupplyChainTracker {
    // State: authorised roles
    address public manufacturer;
    address public distributor;
    address public retailer;

    // Append-only list of status strings (e.g. "Packaged", "Dispatched", "Delivered).
    string[] private statusHistory;

    // Simple “token” balance (reward points) for each participant.
    mapping(address => uint256) private rewardBalance;

    // Fixed reward per successful status update (can be tuned if needed).
    uint256 public constant REWARD_PER_UPDATE = 1;

    // Events
    event StatusUpdated(
        address indexed by,
        string newStatus,
        uint256 indexed timestamp,
        uint256 newRewardBalance
    );

    event ParticipantRewarded(
        address indexed participant,
        uint256 amount,
        uint256 totalRewardBalance
    );

    // Modifiers

    // Restricts a function to the three authorised roles.
    modifier onlyAuthorised() {
        require(
            msg.sender == manufacturer ||
                msg.sender == distributor ||
                msg.sender == retailer,
            "Caller is not authorised"
        );
        _;
    }

    // Constructor

    /**
     * Initialises and stores the three authorised addresses.
     * @param _manufacturer Address of the manufacturer.
     * @param _distributor Address of the distributor.
     * @param _retailer Address of the retailer.
     */
    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0), "Manufacturer is zero address");
        require(_distributor != address(0), "Distributor is zero address");
        require(_retailer != address(0), "Retailer is zero address");

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    // Core functionality

    /**
     * Appends a status entry and updates the caller's reward balance.
     *         Only authorised roles can call this function.
     * @param newStatus Human-readable status string for the product.
     */
    function updateStatus(string memory newStatus) external onlyAuthorised {
        // Basic input validation – prevents useless empty status entries.
        require(bytes(newStatus).length > 0, "Status must not be empty");

        // Append new status – history is append-only (no delete/overwrite).
        statusHistory.push(newStatus);

        // Grant reward points to the caller.
        rewardBalance[msg.sender] += REWARD_PER_UPDATE;

        emit StatusUpdated(
            msg.sender,
            newStatus,
            block.timestamp,
            rewardBalance[msg.sender]
        );

        emit ParticipantRewarded(
            msg.sender,
            REWARD_PER_UPDATE,
            rewardBalance[msg.sender]
        );
    }

    /**
     * Returns the full product tracking history as an array of strings.
     * @dev view function – typically called off-chain, so returning an array
     *      is acceptable even though it copies data to memory.
     */
    function getHistory() external view returns (string[] memory) {
        return statusHistory;
    }

    /**
     * Reports total reward points accumulated by a given participant.
     * @param participant Address whose reward balance is requested.
     */
    function getRewardBalance(
        address participant
    ) external view returns (uint256) {
        return rewardBalance[participant];
    }
}
