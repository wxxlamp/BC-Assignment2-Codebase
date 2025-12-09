// SPDX-License-Identifier: MIT
// Question 1: Decentralized Supply Chain Tracker with Token Incentives
// HUANG Yifei - 21189732
pragma solidity ^0.8.20;

contract Tracker {
    // roles
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;
    
    // statusHsitory, storing status in string array
    string[] public statusHistory;

    // rewardDictionary, storing each participant's reward points
    mapping (address => uint256) public rewardDictionary;
    
    // event, logging every updating
    event StatusUpdated(string newStatus, address indexed sender, uint256 timestampOfUpdate);

    constructor(address _manufacturer, address _distributor, address _retailer){
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    // 1. check whether sender is authorized
    // 2. emission, pushing new status into statusHistory and adding reward point.
    function updateStatus(string memory newStatus) public {
        require(msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer, "Only authorised sender can update status!");
        emit StatusUpdated(newStatus, msg.sender, block.timestamp);
        statusHistory.push(newStatus);
        rewardDictionary[msg.sender] += 1;
    }

    function getHistory() public view returns(string[] memory) {
        return statusHistory;
    }

    function getRewardBalance(address participant) public view returns (uint256) {
        return rewardDictionary[participant];
    }
}