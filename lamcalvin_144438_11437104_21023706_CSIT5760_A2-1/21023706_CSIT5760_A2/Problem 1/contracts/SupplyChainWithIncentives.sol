// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract SupplyChainWithIncentives {
    address private immutable manufacturer;
    address private immutable distributor;
    address private immutable retailer;

    mapping(address => uint256) private rewardBalance;
    string[] private statusHistory;

    enum Role { None, Manufacturer, Distributor, Retailer }
    mapping(address => Role) private roles;

    function roleToString(Role role) private pure returns (string memory) {
        if (role == Role.Manufacturer) return "Manufacturer";
        if (role == Role.Distributor) return "Distributor";
        if (role == Role.Retailer) return "Retailer";
        return "None";
    }

    event StatusUpdated(address indexed updater, string status, uint256 timestamp);
    event RewardIssued(address indexed participant, uint256 amount, uint256 timestamp);

    modifier onlyAuthorized() {
        require(
            roles[msg.sender] == Role.Manufacturer ||
            roles[msg.sender] == Role.Distributor ||
            roles[msg.sender] == Role.Retailer,
            "Not authorized, please use an authorized address"
        );
        _;
    }

    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(
            _manufacturer != _distributor &&
            _manufacturer != _retailer &&
            _distributor != _retailer,
            "Please use 3 different addresses for all roles"
        );
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;

        roles[_manufacturer] = Role.Manufacturer;
        roles[_distributor] = Role.Distributor;
        roles[_retailer] = Role.Retailer;
    }

    function newStatus(string memory status) public onlyAuthorized {
        string memory entry = string(
            abi.encodePacked("Status: ", status, " by ", roleToString(roles[msg.sender]), " ")
        );
        statusHistory.push(entry);
        rewardBalance[msg.sender] += 10;

        emit StatusUpdated(msg.sender, status, block.timestamp);
        emit RewardIssued(msg.sender, 10, block.timestamp);
    }

    function getHistory() public view returns (string[] memory) {
        return statusHistory;
    }

    function getRewardBalance(address participant) public view returns (uint256) {
        return rewardBalance[participant];
    }
}
