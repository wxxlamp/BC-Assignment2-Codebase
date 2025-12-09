// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title SupplyChainTracker
 * @dev A decentralized supply chain tracking system with token incentives
 * that tracks product journey and rewards participants for valid updates.
 * Maintains state machine with sequential transitions enforced by role-based access.
 */
contract SupplyChainTracker {
    // State Variables
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;
    address public immutable consumer;
    
    // Tracking storage
    string[] private productHistory;
    mapping(address => uint256) private rewardBalances;
    
    // State management
    enum ProductState { Uncreated, Created, Packaged, Shipped, Delivered }
    ProductState public currentState;
    
    // Constants
    uint256 public constant REWARD_AMOUNT = 1 ether; // Fixed reward in wei
    
    // Events
    event StatusUpdated(
        address indexed participant,
        string newStatus,
        uint256 timestamp,
        uint256 totalUpdates
    );
    event RewardCredited(
        address indexed participant,
        uint256 amount,
        uint256 newBalance
    );

    /**
     * @dev Initialize contract with authorized participant addresses
     * @param _manufacturer Address of the manufacturer
     * @param _distributor Address of the distributor
     * @param _retailer Address of the retailer
     * @param _consumer Address of the consumer
     */
    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer, 
        address _consumer
    ) {
        // Input validation
        require(_manufacturer != address(0), "Manufacturer address cannot be zero");
        require(_distributor != address(0), "Distributor address cannot be zero");
        require(_retailer != address(0), "Retailer address cannot be zero");
        require(_consumer != address(0), "Consumer address cannot be zero");
        
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
        consumer = _consumer;
        
        // Initialize state and history
        currentState = ProductState.Uncreated;
        productHistory.push("Product Uncreated at Origin");
    }

    /**
     * @dev Appends a status entry and updates the caller's reward balance
     * @param newStatus The new status description
     */
    function updateStatus(string memory newStatus) public {
        // Input validation
        require(bytes(newStatus).length > 0, "Status cannot be empty");
        require(bytes(newStatus).length <= 256, "Status too long");
        
        // State machine logic with role-based access control
        if (currentState == ProductState.Uncreated) {
            require(msg.sender == manufacturer, "Only manufacturer can update from Uncreated (creating) state");
            currentState = ProductState.Created;
        } else if (currentState == ProductState.Created) {
            require(msg.sender == distributor, "Only distributor can update from Created (packaging) state");
            currentState = ProductState.Packaged;
        } else if (currentState == ProductState.Packaged) {
            require(msg.sender == retailer, "Only retailer can update from Packaged (shipping) state");
            currentState = ProductState.Shipped;
        } else if (currentState == ProductState.Shipped) {
            require(msg.sender == consumer, "Only consumer can update from Shipped (delivering) state");
            currentState = ProductState.Delivered;
        } else {
            revert("Product journey already completed");
        }
        
        // Add new status to history
        productHistory.push(newStatus);
        
        // Credit rewards to participant
        rewardBalances[msg.sender] += REWARD_AMOUNT;
        
        // Emit events
        emit StatusUpdated(
            msg.sender,
            newStatus,
            block.timestamp,
            productHistory.length
        );
        
        emit RewardCredited(
            msg.sender,
            REWARD_AMOUNT,
            rewardBalances[msg.sender]
        );
    }

    /**
     * @dev Returns the full product tracking history
     * @return Array of all status updates in chronological order
     */
    function getHistory() public view returns (string[] memory) {
        return productHistory;
    }

    /**
     * @dev Reports total reward points accumulated by a given participant
     * @param participant Address to check balance for
     * @return Current reward balance in wei
     */
    function getRewardBalance(address participant) public view returns (uint256) {
        require(participant != address(0), "Participant address cannot be zero");
        require(
            participant == manufacturer ||
            participant == distributor ||
            participant == retailer ||
            participant == consumer,
            "Address is not a known participant"
        );
        return rewardBalances[participant];
    }

    /**
     * @dev Get current state as string for UI display
     * @return String representation of current state
     */
    function getCurrentState() public view returns (string memory) {
        if (currentState == ProductState.Uncreated) return "Uncreated";
        if (currentState == ProductState.Created) return "Created";
        if (currentState == ProductState.Packaged) return "Packaged";
        if (currentState == ProductState.Shipped) return "Shipped";
        if (currentState == ProductState.Delivered) return "Delivered";
        return "Unknown";
    }
}