// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

contract SupplyChainTracker {
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    string[] private history;
    uint256 public constant TOKEN_REWARD = 1;

    mapping(address => uint256) public rewardBalance;

    event StatusUpdated(address indexed participant, string newStatus, uint256 timestamp);

    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0), "Manufacturer cannot be zero address");
        require(_distributor != address(0), "Distributor cannot be zero address");
        require(_retailer != address(0), "Retailer cannot be zero address");
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    modifier onlyAuthorisedwithStatus(string memory newStatus) {
        if (msg.sender == manufacturer) {
            require(
                keccak256(bytes(newStatus)) == keccak256(bytes("Packaged")),
                "Manufacturer can only set status to 'Packaged'"
            );
        } else if (msg.sender == distributor) {
            require(
                keccak256(bytes(newStatus)) == keccak256(bytes("Dispatched")),
                "Distributor can only set status to 'Dispatched'"
            );
        } else if (msg.sender == retailer) {
            require(
                keccak256(bytes(newStatus)) == keccak256(bytes("Delivered")),
                "Retailer can only set status to 'Delivered'"
            );
        } else {
            revert("Unauthorised participant");
        }
            _;
    }

    function updateStatus(string memory newStatus) public onlyAuthorisedwithStatus(newStatus) {
        history.push(newStatus);
        rewardBalance[msg.sender] += TOKEN_REWARD;
        emit StatusUpdated(msg.sender, newStatus, block.timestamp);
    }

    function getHistory() public view returns (string[] memory) {
        return history;
    }

    function getRewardBalance(address participant) public view returns (uint256) {
        return rewardBalance[participant];
    }
}
