// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title RewardToken
 * @dev Minimal internal reward token for representing rewards within the SupplyChainTracker.
 *      This token is used to track and reward participants for updating product status.
 */
contract RewardToken {
    string public name = "SupplyChainReward";
    string public symbol = "SCR";
    uint8 public decimals = 18;
    mapping(address => uint256) public balances;
    address public minter;
    event Transfer(address indexed from, address indexed to, uint256 value);

    constructor() {
        minter = msg.sender;
    }

    function mint(address to, uint256 amount) external {
        require(msg.sender == minter, "Only minter can mint");
        balances[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function balanceOf(address who) external view returns (uint256) {
        return balances[who];
    }
}

/**
 * @title SupplyChainTracker
 * @dev Decentralized supply chain tracking system with token incentives.
 *      Tracks product journey from origin to consumer and rewards participants
 *      (manufacturer, distributor, retailer) for honest and timely updates.
 */
contract SupplyChainTracker {
    address public manufacturer;
    address public distributor;
    address public retailer;

    string[] public history; // Append-only list of product status strings
    RewardToken public rewardToken; // Internal reward token contract
    uint256 public constant REWARD_PER_UPDATE = 1e18; // 1 SCR per update

    event StatusUpdated(string status, address indexed actor);

    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || msg.sender == distributor || msg.sender == retailer,
            "Not authorized"
        );
        _;
    }

    /**
     * @dev Initializes the supply chain tracker with three authorized addresses
     * @param _manufacturer Address of the manufacturer
     * @param _distributor Address of the distributor
     * @param _retailer Address of the retailer
     */
    constructor(address _manufacturer, address _distributor, address _retailer) {
        require(_manufacturer != address(0), "Invalid manufacturer address");
        require(_distributor != address(0), "Invalid distributor address");
        require(_retailer != address(0), "Invalid retailer address");
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
        rewardToken = new RewardToken();
    }

    /**
     * @dev Updates product status and rewards the caller
     * @param newStatus The new status string to append to history
     * @notice Only authorized roles (manufacturer, distributor, retailer) can call this
     * @notice Each valid update earns a fixed reward token (1 SCR)
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        require(bytes(newStatus).length > 0, "Status cannot be empty");
        history.push(newStatus);
        rewardToken.mint(msg.sender, REWARD_PER_UPDATE);
        emit StatusUpdated(newStatus, msg.sender);
    }

    /**
     * @dev Returns the complete product tracking history
     * @return Array of all status strings recorded so far
     */
    function getHistory() external view returns (string[] memory) {
        return history;
    }

    /**
     * @dev Returns the total reward balance for a given participant
     * @param participant Address of the participant to query
     * @return Total reward tokens accumulated by the participant
     */
    function getRewardBalance(address participant) external view returns (uint256) {
        require(participant != address(0), "Invalid participant address");
        return rewardToken.balanceOf(participant);
    }
}

