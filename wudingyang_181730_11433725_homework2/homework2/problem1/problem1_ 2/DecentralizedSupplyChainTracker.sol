// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract DecentralizedSupplyChainTracker {
    enum Role { MANUFACTURER, DISTRIBUTOR, RETAILER, NONE }

    address private immutable _manufacturer;
    address private immutable _distributor;
    address private immutable _retailer;

    string[] private _productHistory;
    mapping(address => uint256) private _rewardBalances;
    uint256 public constant REWARD_PER_UPDATE = 100;

    event StatusUpdated(address indexed participant, string status, uint256 timestamp);
    event RewardIssued(address indexed participant, uint256 amount);

    constructor(
        address manufacturer,
        address distributor,
        address retailer
    ) {
        require(manufacturer != address(0), "Manufacturer address cannot be zero");
        require(distributor != address(0), "Distributor address cannot be zero");
        require(retailer != address(0), "Retailer address cannot be zero");

        _manufacturer = manufacturer;
        _distributor = distributor;
        _retailer = retailer;
    }

    modifier onlyAuthorized() {
        bool isAuthorized =
            msg.sender == _manufacturer ||
            msg.sender == _distributor ||
            msg.sender == _retailer;
        require(isAuthorized, "Unauthorized: Not an authorized role");
        _;
    }

    function updateStatus(string memory newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "New status cannot be empty");

        _productHistory.push(newStatus);
        _rewardBalances[msg.sender] += REWARD_PER_UPDATE;

        emit StatusUpdated(msg.sender, newStatus, block.timestamp);
        emit RewardIssued(msg.sender, REWARD_PER_UPDATE);
    }

    function getHistory() external view returns (string[] memory) {
        return _productHistory;
    }

    function getRewardBalance(address participant) external view returns (uint256) {
        require(participant != address(0), "Participant address cannot be zero");
        return _rewardBalances[participant];
    }

    function getRole(address account) external view returns (Role) {
        if (account == _manufacturer) return Role.MANUFACTURER;
        if (account == _distributor) return Role.DISTRIBUTOR;
        if (account == _retailer) return Role.RETAILER;
        return Role.NONE;
    }
}