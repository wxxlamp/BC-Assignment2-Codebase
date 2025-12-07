// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract SupplyChain {
    address public manufacturer;
    address public distributor;
    address public retailer;

    string[] public history;
    mapping(address => uint256) public rewards;
    uint256 public rewardPerUpdate = 1;

    event StatusUpdated(address indexed sender, string status, uint256 newBalance);

    modifier onlyAuthorized() {
        require(msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer, "Not authorized");
        _;
    }

    constructor(address _manufacturer, address _distributor, address _retailer) {
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    function updateStatus(string memory newStatus) public onlyAuthorized {
        history.push(newStatus);
        rewards[msg.sender] += rewardPerUpdate;
        emit StatusUpdated(msg.sender, newStatus, rewards[msg.sender]);
    }

    function getHistory() public view returns (string[] memory) {
        return history;
    }

    function getRewardBalance(address participant) public view returns (uint256) {
        return rewards[participant];
    }
}
