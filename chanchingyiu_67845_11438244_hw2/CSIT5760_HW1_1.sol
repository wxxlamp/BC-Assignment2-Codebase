pragma solidity ^0.8.24;

contract SupplyChainTracker {
    // Roles enum for clarity
    enum Role { Manufacturer, Distributor, Retailer }

    // Struct to store participant info
    struct Participant {
        address wallet;
        uint256 rewardBalance;
    }

    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    string[] private _history;

    // Contains the reward balance for each actor
    mapping(address => uint256) private _rewardBalances;

    // Fixed reward amount per valid update
    uint256 public constant REWARD_AMOUNT = 10;

    event StatusUpdated(address indexed by, string newStatus);
    event RewardEarned(address indexed by, uint256 amount);

    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer ||
            msg.sender == distributor ||
            msg.sender == retailer,
            "Unauthorized"
        );
        _;
    }

    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0), "Manufacturer address cannot be zero");
        require(_distributor != address(0), "Distributor address cannot be zero");
        require(_retailer != address(0), "Retailer address cannot be zero");
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    function updateStatus(string memory newStatus) external onlyAuthorized {
        // Record status to history
        _history.push(newStatus);

        // Asigns a reward to the actor
        _rewardBalances[msg.sender] += REWARD_AMOUNT;

        emit StatusUpdated(msg.sender, newStatus);
        emit RewardEarned(msg.sender, REWARD_AMOUNT);
    }

    function getHistory() external view returns (string[] memory) {
        return _history;
    }

    function getRewardBalance(address participant) external view returns (uint256) {
        return _rewardBalances[participant];
    }
}