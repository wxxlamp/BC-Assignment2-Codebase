// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Using OpenZeppelin’s standard ERC20 implementation for security and reliability
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title SupplyChainTracker
 * @notice Decentralized supply chain tracker with ERC20-based incentive rewards.
 *
 * Roles:
 * - manufacturer
 * - distributor
 * - retailer
 *
 * Only these three authorized participants can append new status entries.
 * Each valid status update mints ERC20 tokens as rewards.
 */
contract SupplyChainTracker is ERC20 {
    // ------------------------------------------------------------------------
    // State: roles & authorization
    // ------------------------------------------------------------------------
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    // Quick lookup for access control
    mapping(address => bool) public isAuthorized;

    // ------------------------------------------------------------------------
    // State: product status history (append-only)
    // ------------------------------------------------------------------------
    string[] private statusHistory; // Immutable historical record

    // Fixed reward amount for each valid update (1 full ERC20 token)
    uint256 public immutable rewardPerUpdate;

    // ------------------------------------------------------------------------
    // Events
    // ------------------------------------------------------------------------
    /// @notice Emitted whenever a new status entry is appended
    event StatusUpdated(
        address indexed updater,
        string status,
        uint256 timestamp,
        uint256 newIndex
    );

    /// @notice Emitted whenever a participant receives ERC20 reward tokens
    event RewardEarned(
        address indexed participant,
        uint256 amount,
        uint256 newBalance
    );

    // ------------------------------------------------------------------------
    // Modifiers
    // ------------------------------------------------------------------------
    modifier onlyAuthorized() {
        require(isAuthorized[msg.sender], "Unauthorized: Unauthorized user");
        _;
    }

    // ------------------------------------------------------------------------
    // Constructor
    // ------------------------------------------------------------------------
    /**
     * @param _manufacturer Address of the manufacturer
     * @param _distributor Address of the distributor
     * @param _retailer Address of the retailer
     *
     * ERC20 Token:
     * - Name:  Supply Chain Reward Token
     * - Symbol: SCRT
     */
    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) ERC20("SupplyChainCoin", "SCC") {
        require(_manufacturer != address(0), "Manufacturer cannot be zero");
        require(_distributor != address(0), "Distributor cannot be zero");
        require(_retailer != address(0), "Retailer cannot be zero");

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;

        isAuthorized[_manufacturer] = true;
        isAuthorized[_distributor] = true;
        isAuthorized[_retailer] = true;

        // Mint 1 full token per update (using standard ERC20 decimals = 18)
        rewardPerUpdate = 1 * (10 ** decimals());
    }

    // ------------------------------------------------------------------------
    // Core logic
    // ------------------------------------------------------------------------
    /**
     * @notice Appends a new product status and mints reward tokens.
     * @dev Only manufacturer, distributor, or retailer may call this function.
     * @param newStatus Human-readable status string (e.g., "Packaged", "Shipped").
     */
    function updateStatus(string calldata newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "Status cannot be empty");

        statusHistory.push(newStatus);
        uint256 index = statusHistory.length - 1;

        // Mint ERC20 reward tokens to the caller
        _mint(msg.sender, rewardPerUpdate);

        // Emit audit trail events
        emit StatusUpdated(msg.sender, newStatus, block.timestamp, index);
        emit RewardEarned(msg.sender, rewardPerUpdate, balanceOf(msg.sender));
    }

    // ------------------------------------------------------------------------
    // View functions
    // ------------------------------------------------------------------------
    /**
     * @notice Returns the full immutable history of status updates.
     */
    function getHistory() external view returns (string[] memory) {
        return statusHistory;
    }

    /**
     * @notice Returns reward balance of a given participant.
     * @dev Provided to match assignment interface; internally uses ERC20 balanceOf().
     */
    function getRewardBalance(address participant)
        external
        view
        returns (uint256)
    {
        return balanceOf(participant);
    }

    /**
     * @notice Returns the number of status entries recorded.
     */
    function getHistoryLength() external view returns (uint256) {
        return statusHistory.length;
    }

    function getManufacturerAddress() external view returns (address) {
    return manufacturer;
    }

    function getDistributorAddress() external view returns (address) {
        return distributor;
    }

    function getRetailerAddress() external view returns (address) {
        return retailer;
    }

    function getEachFullCoin() external view returns (uint256) {
    return rewardPerUpdate;
    }


}
