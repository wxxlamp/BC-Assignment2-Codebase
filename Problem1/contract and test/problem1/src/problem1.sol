// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract SupplyChainTracker {
    // Authorized roles
    address public immutable manufacturers;
    address public immutable distributors;
    address public immutable retailers;

    // Product tracking history
    string[] private statusHistory;
    // Reward balances for participants
    mapping(address => uint256) private rewardBalance;
    // Fixed reward amount per valid update
    uint256 public constant REWARD_AMOUNT = 10;
    // Event emitted on status update
    event StatusUpdated(address indexed contributor, string newStatus, uint256 reward);

    // Modifier to restrict access to authorized roles only
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturers || msg.sender == distributors || msg.sender == retailers,
            "Unauthorized access"
        );
        _;
    }

    //Initializes the contract with authorized participants
    constructor(address _manufacturer, address _distributor, address _retailer){
        require(_manufacturer != address(0), "Invalid manufacturer address");
        require(_distributor != address(0), "Invalid distributor address");
        require(_retailer != address(0), "Invalid retailer address");
        manufacturers = _manufacturer;
        distributors = _distributor;
        retailers = _retailer;
    }

    // Function to update status and reward participants
    function updateStatus(string memory newStatus) external onlyAuthorized{
        // Check the empty status
        require(bytes(newStatus).length > 0, "Status cannot be empty");
        // Add new status to history
        statusHistory.push(newStatus);
        // Update reward balance for the contributor
        rewardBalance[msg.sender] += REWARD_AMOUNT;
        // Emit event for status update
        emit StatusUpdated(msg.sender, newStatus, REWARD_AMOUNT);
    }
    
    // Returns the complete product tracking history
    function getHistory() external view returns (string[] memory) {
        return statusHistory;
    }

    // Returns the reward balance for a specific participant
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }



}