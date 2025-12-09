// SPDX-License-Identifier: MIT
pragma solidity 0.8.21; //fix: change ^ to exact version

contract SupplyChainTracker {
    //fix:add immutable 
    address immutable private manufacturer;
    address immutable private distributor;
    address immutable private retailer;

    string[] private history;
    mapping(address => uint256) private rewardBalance;

    event StatusUpdated(address indexed updater, string status, uint256 timestamp);

    constructor(address _manufacturer, address _distributor, address _retailer) {
        //fix:add 3 require to check 0 address.
        require(_manufacturer != address(0));
        require(_distributor != address(0));
        require(_retailer != address(0));
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    
    function getManufacturer() public view returns (address) {
        return manufacturer;
    }

    function getDistributor() public view returns (address) {
        return distributor;
    }

    function getRetailer() public view returns (address) {
        return retailer;
    }

    function updateStatus(string memory newStatus) public {
        require(
            msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer,
            "Not authorized"
        );
        history.push(newStatus);
        rewardBalance[msg.sender] += 1;
        emit StatusUpdated(msg.sender, newStatus, block.timestamp);
    }

    function getHistory() public view returns (string[] memory) {
        return history;
    }

    function getRewardBalance(address participant) public view returns (uint256) {
        return rewardBalance[participant];
    }
}
