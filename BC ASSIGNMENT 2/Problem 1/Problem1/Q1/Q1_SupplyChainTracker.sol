// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
interface IERC20 {
    function transfer(address, uint256) external returns (bool);
    function transferfrom(address, address, uint256) external returns (bool);
    function balanceOf(address) external view returns (uint256);
}

contract SupplyChainTracker {
    // --- State Variables ---
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;
    
    // Product status history (append-only)
    string[] private statusHistory;
    
    // Fixed reward amount per valid update
    uint256 public constant REWARD_AMOUNT = 10;

    IERC20 public immutable token;

    // --- Events ---
    event StatusUpdated(string newStatus, address indexed updatedBy);

    event RewardGranted(address indexed participant, uint256 amount);

    // --- Modifiers ---
    
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || 
            msg.sender == distributor || 
            msg.sender == retailer,
            "SupplyChainTracker: Caller is not authorized"
        );
        _;
    }

    // --- Constructor ---

    constructor(
        address _manufacturer,
        address _distributor, 
        address _retailer,
        address _token
    ) {
        require(_manufacturer != address(0), "SupplyChainTracker: Invalid manufacturer address");
        require(_distributor != address(0), "SupplyChainTracker: Invalid distributor address");
        require(_retailer != address(0), "SupplyChainTracker: Invalid retailer address");
        require(_token != address(0), "SupplyChainTracker: Invalid token address");

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
        token = IERC20(_token);
        
        // Initialize with first status
        statusHistory.push("Contract Deployed - Supply Chain Initialized");
    }

    // --- Core Functions ---
  
    function updateStatus(string calldata newStatus) external onlyAuthorized {
        // Validate input
        require(bytes(newStatus).length > 0, "SupplyChainTracker: Status cannot be empty");
        
        // Record new status in history
        statusHistory.push(newStatus);
        
        // Grant reward points to participant
        token.transfer(msg.sender, REWARD_AMOUNT);
        
        // Emit events for external monitoring
        emit StatusUpdated(newStatus, msg.sender);
        emit RewardGranted(msg.sender, REWARD_AMOUNT);
    }

    function getHistory() external view returns (string[] memory) {
        return statusHistory;
    }

    function getRewardBalance(address participant) external view returns (uint256) {
        return token.balanceOf(participant);
    }

    function getStatusCount() external view returns (uint256) {
        return statusHistory.length;
    }
}