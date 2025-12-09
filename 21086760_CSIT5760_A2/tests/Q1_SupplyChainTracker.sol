// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

/// @title Supply Chain Tracker with Incentives
/// @notice Allows three roles (Manufacturer/Distributor/Retailer) to append status; rewards are granted for each valid update;
///         Maintains a structured history (actor/role/status/timestamp); prevents duplicates; supports slice querying; emits rich events.
contract SupplyChainTracker {
    // Role codes: 1=manufacturer, 2=distributor, 3=retailer
    uint8 private constant ROLE_MANU = 1;
    uint8 private constant ROLE_DIST = 2;
    uint8 private constant ROLE_RETL = 3;

    // Reward points for each successful update (can be changed to immutable/configurable, fixed here for simplicity)
    uint256 public constant REWARD_PER_UPDATE = 1;

    // Participant addresses
    address public manufacturer;
    address public distributor;
    address public retailer;

    // Address => Role Code
    mapping(address => uint8) public roleOf;

    // Address => Reward Points
    mapping(address => uint256) public rewardBalance;

    // Single historical record entry
    struct Entry {
        address actor;
        uint8 role;
        string status;
        uint64 timestamp;
    }

    Entry[] private history;

    event StatusUpdated(
        uint256 indexed index,      // Index of the current entry in the history array
        address indexed actor,      // The address that initiated the update
        uint8 indexed role,         // The role of the actor (1/2/3)
        string status,              // The status text
        uint64 timestamp            // Timestamp of the update
    );

    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(_manufacturer != address(0) && _distributor != address(0) && _retailer != address(0), "zero addr");
        manufacturer = _manufacturer;
        distributor  = _distributor;
        retailer     = _retailer;

        roleOf[_manufacturer] = ROLE_MANU;
        roleOf[_distributor]  = ROLE_DIST;
        roleOf[_retailer]     = ROLE_RETL;
    }

    modifier onlyRole() {
        uint8 r = roleOf[msg.sender];
        require(r == ROLE_MANU || r == ROLE_DIST || r == ROLE_RETL, "not authorized role");
        _;
    }

    /// @notice Appends a new status update to the supply chain history
    /// @dev Must be non-empty; <=64 bytes; must not be identical to the last status
    /// @param newStatus The status description to add
    function updateStatus(string calldata newStatus) external onlyRole {
        bytes memory b = bytes(newStatus);
        require(b.length > 0, "empty status");
        require(b.length <= 64, "status too long");

        if (history.length > 0) {
            Entry storage last = history[history.length - 1];
            require(keccak256(bytes(last.status)) != keccak256(b), "same as last");
        }

        uint8 r = roleOf[msg.sender];
        uint256 idx = history.length;
        history.push(Entry({
            actor: msg.sender,
            role: r,
            status: newStatus,
            timestamp: uint64(block.timestamp)
        }));
        
        // Grant reward for the successful update
        rewardBalance[msg.sender] += REWARD_PER_UPDATE;

        emit StatusUpdated(idx, msg.sender, r, newStatus, uint64(block.timestamp));
    }

    /// @notice Retrieves an array of all status strings in chronological order
    /// @return statuses Array of status descriptions
    function getHistory() external view returns (string[] memory statuses) {
        uint256 len = history.length;
        if (len == 0) {
            return new string[](0);
        }
        
        statuses = new string[](len);
        for (uint256 i = 0; i < len; i++) {
            statuses[i] = history[i].status;
        }
    }

    /// @notice Retrieves the reward balance for a specific participant
    /// @param participant The address to query
    /// @return The total reward points accumulated
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }

    /// @notice Returns the total number of status updates made
    /// @return The length of the history array
    function totalUpdates() external view returns (uint256) {
        return history.length;
    }

    /// @notice Returns the most recent status entry
    /// @return The last Entry in the history array
    function getLastStatus() external view returns (Entry memory) {
        require(history.length > 0, "no history");
        return history[history.length - 1];
    }

    /// @notice Retrieves a slice of the history between start (inclusive) and end (exclusive) indices
    /// @param start Starting index (inclusive)
    /// @param end Ending index (exclusive)
    /// @return actors Array of addresses who made updates
    /// @return roles Array of role codes
    /// @return statuses Array of status descriptions
    /// @return timestamps Array of update timestamps
    function getHistorySlice(uint256 start, uint256 end)
        external
        view
        returns (
            address[] memory actors,
            uint8[] memory roles,
            string[] memory statuses,
            uint64[] memory timestamps
        )
    {
        require(start <= end, "bad range");
        require(end <= history.length, "out of bounds");
        uint256 n = end - start;

        actors = new address[](n);
        roles = new uint8[](n);
        statuses = new string[](n);
        timestamps = new uint64[](n);

        for (uint256 i = 0; i < n; i++) {
            Entry storage e = history[start + i];
            actors[i] = e.actor;
            roles[i] = e.role;
            statuses[i] = e.status;
            timestamps[i] = e.timestamp;
        }
    }
}
