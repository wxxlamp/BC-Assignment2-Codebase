// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract SupplyChainTracker {
    address public manufacturer;
    address public distributor;
    address public retailer;

    string[] private history;
    mapping(address => uint256) private rewardBalance;

    uint256 public constant REWARD = 10;

    event StatusUpdated(address indexed actor, string status, uint256 reward);

    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer ||
            msg.sender == distributor ||
            msg.sender == retailer,
            "Not authorized"
        );
        _;
    }
    
    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(_manufacturer != address(0), "manufacturer is zero");
        require(_distributor != address(0), "distributor is zero");
        require(_retailer != address(0), "retailer is zero");

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }


    function updateStatus(string memory newStatus) external onlyAuthorized {
        history.push(newStatus);
        rewardBalance[msg.sender] += REWARD;

        emit StatusUpdated(msg.sender, newStatus, REWARD);
    }

    function getHistory() external view returns (string[] memory) {
        return history;
    }

    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }
}
