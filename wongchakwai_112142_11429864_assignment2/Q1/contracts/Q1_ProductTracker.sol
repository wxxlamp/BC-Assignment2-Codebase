// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

// given contract interface
interface IProductRecord {
    /**
     * Appends a status entry and updates the caller’s reward balance (restricted to authorized roles).
     * @param newStatus The new status to be recorded (Packaged, Dispatched, Delivered)
     */
    function updateStatus(string memory newStatus) external;

    /**
     * Returns the full product tracking history. From earliest to latest.
     * @return An array of status strings representing the history.
     */
    function getHistory() external view returns (string[] memory);

    /**
     * Reports total reward points accumulated by a given participant.
     * @param participant The address of the participant.
     */
    function getRewardBalance(
        address participant
    ) external view returns (uint256);
}

contract ProductRecord is IProductRecord {
    // enum for all possible product status
    enum Status {
        Packaged,
        Dispatched,
        Delivered
    }

    // struct for status record updates
    struct StatusRecord {
        uint256 timestamp;
        address submitter;
        Status status;
    }

    // authorized addresses that can submit records
    address private immutable manufacturer;
    address private immutable distributor;
    address private immutable retailer;
    // mapping of product ID to array of records
    StatusRecord[] private statusRecords;
    // reward token amount for submitting a record
    uint256 public constant rewardAmount = 1;
    // balance
    mapping(address => uint256) private rewardBalances;

    // Event emitted when a new status record is added
    event StatusRecorded(
        address indexed submitter,
        Status status,
        uint256 timestamp
    );

    // modifier to check if the caller is authorized
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer ||
                msg.sender == distributor ||
                msg.sender == retailer,
            "Not authorized"
        );
        _;
    }

    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) {
        require(_manufacturer != address(0), "manufacturer zero address");
        require(_distributor != address(0), "distributor zero address");
        require(_retailer != address(0), "retailer zero address");

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
    }

    // IProductRecord interface implementation

    /**
     * @dev Update the status of the product and reward the submitter.
     * @param newStatus The new status to be recorded (Packaged, Dispatched, Delivered)
     * @notice Only authorized participants can call this function.
     * Emits a {StatusRecorded} event upon successful status update.
     */
    function updateStatus(string memory newStatus) external onlyAuthorized {
        Status statusEnum = stringToStatus(newStatus);
        StatusRecord memory newRecord = StatusRecord({
            timestamp: block.timestamp,
            submitter: msg.sender,
            status: statusEnum
        });
        statusRecords.push(newRecord);
        rewardBalances[msg.sender] += rewardAmount;
        emit StatusRecorded(msg.sender, statusEnum, block.timestamp);
    }

    /**
     * @dev Retrieve the history of status records for the product.
     * @return An array of status strings representing the history.
     */
    function getHistory() external view returns (string[] memory) {
        uint256 len = statusRecords.length;
        string[] memory history = new string[](len);
        // populate history array from earliest to latest
        for (uint256 i = 0; i < len; i++) {
            history[i] = statusToString(statusRecords[i].status);
        }
        return history;
    }

    /**
     * @dev Get the reward token balance for a participant.
     * @param participant The address of the participant.
     * @return The reward token balance of the participant.
     */
    function getRewardBalance(
        address participant
    ) external view returns (uint256) {
        return rewardBalances[participant];
    }

    //
    // private functions
    //
    /**
     *
     * @param status status enum to be converted
     * @return The string representation of the status enum
     */
    function statusToString(
        Status status
    ) private pure returns (string memory) {
        if (status == Status.Packaged) return "Packaged";
        if (status == Status.Dispatched) return "Dispatched";
        if (status == Status.Delivered) return "Delivered";
        revert("Invalid status");
    }

    /**
     *
     * @param statusStr status string to be converted
     */
    function stringToStatus(
        string memory statusStr
    ) private pure returns (Status) {
        // create hash of input string
        bytes32 statusHash = keccak256(abi.encodePacked(statusStr));
        // compare hash of strings for efficiency
        if (statusHash == keccak256(abi.encodePacked("Packaged")))
            return Status.Packaged;
        if (statusHash == keccak256(abi.encodePacked("Dispatched")))
            return Status.Dispatched;
        if (statusHash == keccak256(abi.encodePacked("Delivered")))
            return Status.Delivered;
        revert("Invalid status string");
    }
}
