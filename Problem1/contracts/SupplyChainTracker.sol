// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title SupplyChainTracker
/// @notice Supply chain tracking contract: append-only history by roles and reward points for updates (simple internal points, not ERC20)
contract SupplyChainTracker {
    // Roles
    address public manufacturer;
    address public distributor;
    address public retailer;

    // Append-only history
    string[] private history;

    // Reward (points) accounting
    mapping(address => uint256) private rewardBalance;
    uint256 public immutable rewardPerUpdate = 1;

    // Events
    event StatusUpdated(address indexed by, string status, uint256 timestamp);
    event RewardAwarded(address indexed to, uint256 amount);
    event DistributorChanged(address indexed oldAddr, address indexed newAddr);
    event RetailerChanged(address indexed oldAddr, address indexed newAddr);

    /// @param _manufacturer Initial manufacturer
    /// @param _distributor Initial distributor
    /// @param _retailer Initial retailer
    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0) && _distributor != address(0) && _retailer != address(0), "zero addr");
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
        history.push("Created");
    }

    modifier onlyAuthorized() {
        require(msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer, "not authorized");
        _;
    }

    /// @notice Append a status (roles only)
    function updateStatus(string calldata newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "empty status");
        history.push(newStatus);

        if (rewardPerUpdate > 0) {
            rewardBalance[msg.sender] += rewardPerUpdate;
            emit RewardAwarded(msg.sender, rewardPerUpdate);
        }

        emit StatusUpdated(msg.sender, newStatus, block.timestamp);
    }

    /// @notice Returns the full history (be careful with gas; intended for short lists)
    function getHistory() external view returns (string[] memory) {
        return history;
    }

    /// @notice Returns the reward point balance of a participant
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }

    /// @notice Only the manufacturer can change distributor / retailer (simple governance)
    function setDistributor(address _distributor) external {
        require(msg.sender == manufacturer, "only manufacturer");
        require(_distributor != address(0), "zero");
        address old = distributor;
        distributor = _distributor;
        emit DistributorChanged(old, _distributor);
    }

    function setRetailer(address _retailer) external {
        require(msg.sender == manufacturer, "only manufacturer");
        require(_retailer != address(0), "zero");
        address old = retailer;
        retailer = _retailer;
        emit RetailerChanged(old, _retailer);
    }
}
