// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract SupplyChainTracker is ERC20 {
    enum Role { Manufacturer, Distributor, Retailer, None }

    struct StatusRecord {
        address updater;
        Role updaterRole;
        string status;
        uint256 timestamp;
    }

    mapping(bytes32 => StatusRecord[]) private _productHistories;

    // Store the three authorized addresses explicitly
    address public immutable manufacturer;
    address public immutable distributor;
    address public immutable retailer;

    uint256 public constant REWARD_PER_UPDATE = 10 * 10**18;

    event RolesInitialized(
        address indexed manufacturer,
        address indexed distributor,
        address indexed retailer
    );

    event StatusUpdated(
        bytes32 indexed productId,
        address indexed updater,
        Role indexed updaterRole,
        string newStatus,
        uint256 timestamp
    );

    constructor(
        address _manufacturer,
        address _distributor,
        address _retailer
    ) ERC20("SupplyChainRewardToken", "SCRT") {
        require(_manufacturer != address(0), "Zero address not allowed");
        require(_distributor != address(0), "Zero address not allowed");
        require(_retailer != address(0), "Zero address not allowed");

        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;

        emit RolesInitialized(_manufacturer, _distributor, _retailer);
    }

    function updateStatus(bytes32 productId, string calldata newStatus) external {
        // 🔒 Explicit role assignment + authorization check
        Role callerRole;
        if (msg.sender == manufacturer) {
            callerRole = Role.Manufacturer;
        } else if (msg.sender == distributor) {
            callerRole = Role.Distributor;
        } else if (msg.sender == retailer) {
            callerRole = Role.Retailer;
        } else {
            revert("Unauthorized: not an authorized role");
        }

        require(bytes(newStatus).length > 0, "Status cannot be empty");

        _validateStatusForRole(callerRole, newStatus);

        _productHistories[productId].push(StatusRecord({
            updater: msg.sender,
            updaterRole: callerRole,
            status: newStatus,
            timestamp: block.timestamp
        }));

        _mint(msg.sender, REWARD_PER_UPDATE);

        emit StatusUpdated(productId, msg.sender, callerRole, newStatus, block.timestamp);
    }

    function getProductHistory(bytes32 productId) external view returns (StatusRecord[] memory) {
        return _productHistories[productId];
    }

    function getRewardBalance(address participant) external view returns (uint256) {
        require(participant != address(0), "Invalid participant address");
        return balanceOf(participant);
    }

    function _validateStatusForRole(Role role, string calldata status) private pure {
        bytes32 statusHash = keccak256(bytes(status));

        if (role == Role.Manufacturer) {
            require(
                statusHash == keccak256(bytes("Produced")) ||
                statusHash == keccak256(bytes("Quality checked")) ||
                statusHash == keccak256(bytes("Packaged")),
                "Manufacturer: invalid status"
            );
        } else if (role == Role.Distributor) {
            require(
                statusHash == keccak256(bytes("Received from manufacturer")) ||
                statusHash == keccak256(bytes("Shipped to retailer")) ||
                statusHash == keccak256(bytes("In transit")),
                "Distributor: invalid status"
            );
        } else if (role == Role.Retailer) {
            require(
                statusHash == keccak256(bytes("Received from distributor")) ||
                statusHash == keccak256(bytes("On shelf")) ||
                statusHash == keccak256(bytes("Sold to customer")),
                "Retailer: invalid status"
            );
        }
    }
}