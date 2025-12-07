// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26; 
/**
 * ✔ Updated Solidity version from ^0.8.20 → ^0.8.26
 *   to avoid compiler bugs mentioned by Slither.
 */

/**
 * @title SupplyChainTracker（Problem 1）
 * @author Zhuang Yuting
 * @notice A simple supply chain tracking contract that records each product status
 *         from manufacturing to retail. Only authorized roles can update records,
 *         and each valid update earns a small internal reward.
 */
contract SupplyChainTracker {
    // --- Roles ---
    address public manufacturer;
    address public distributor;
    address public retailer;

    // --- Product status history (append-only) ---
    string[] private history;

    // --- Reward system (simple internal points) ---
    mapping(address => uint256) private rewardBalance;
    uint256 public constant REWARD_PER_UPDATE = 1;

    // --- Events ---
    event StatusUpdated(address indexed updater, string status, uint256 reward);
    event RoleChanged(string role, address indexed oldAddress, address indexed newAddress);

    // --- Access control（restricted to authorized roles） ---
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer,
            "Not authorized"
        );
        _;
    }

    /**
     * @dev Initializes the main supply chain participants
     */
    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(
            _manufacturer != address(0) &&
            _distributor != address(0) &&
            _retailer != address(0),
            "Zero address not allowed"
        );

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;

        // add initial record
        history.push("Created");
    }

    /**
     * @notice Append a new product status (only authorized roles)
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "Status cannot be empty");

        history.push(newStatus);
        rewardBalance[msg.sender] += REWARD_PER_UPDATE;

        emit StatusUpdated(msg.sender, newStatus, REWARD_PER_UPDATE);
    }

    /**
     * @notice Returns full product history (immutable)
     */
    function getHistory() external view returns (string[] memory) {
        return history;
    }

    /**
     * @notice Returns how many reward points a participant has earned
     */
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }

    /**
     * @notice Allows the manufacturer to transfer their role
     * ✔ FIX (V6): `_new` → `_newManufacturer` to follow mixedCase naming standards
     */
    function changeManufacturer(address _newManufacturer) external {
        require(msg.sender == manufacturer, "Only manufacturer can change");
        require(_newManufacturer != address(0), "Zero address");
        emit RoleChanged("manufacturer", manufacturer, _newManufacturer);
        manufacturer = _newManufacturer;
    }

    /**
     * @notice Allows the distributor to transfer their role
     * ✔ FIX (V6): `_new` → `_newDistributor`
     */
    function changeDistributor(address _newDistributor) external {
        require(msg.sender == distributor, "Only distributor can change");
        require(_newDistributor != address(0), "Zero address");
        emit RoleChanged("distributor", distributor, _newDistributor);
        distributor = _newDistributor;
    }

    /**
     * @notice Allows the retailer to transfer their role
     * ✔ FIX (V6): `_new` → `_newRetailer`
     */
    function changeRetailer(address _newRetailer) external {
        require(msg.sender == retailer, "Only retailer can change");
        require(_newRetailer != address(0), "Zero address");
        emit RoleChanged("retailer", retailer, _newRetailer);
        retailer = _newRetailer;
    }
}
