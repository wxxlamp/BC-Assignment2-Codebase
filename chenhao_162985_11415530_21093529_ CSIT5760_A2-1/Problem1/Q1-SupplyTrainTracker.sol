// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title Decentralized Supply Chain Tracking
contract SupplyChainSystem is ERC20Permit, Ownable {
    enum Role { None, Manufacturer, Distributor, Retailer }
    enum Status { Created, Packaged, Dispatched, Delivered }

    struct Track {
        uint256 id;
        address manufacturer;
        address distributor;
        address retailer;
    }

    uint256 private nextTrackId;
    mapping(uint256 => Track) public tracks;
    mapping(uint256 => Status[]) private histories;
    mapping(uint256 => mapping(address => Role)) public trackRoles;
    mapping(address => uint256) private rewardBalance;

    uint256 public constant REWARD_PER_UPDATE = 1 * 10**18;

    event TrackCreated(address manufacturer, address distributor, address retailer, uint256 trackId);
    event StatusUpdated(uint256 trackId, address updater, Status status, uint256 timestamp);

    constructor() ERC20("SupplyChainToken", "SCT") ERC20Permit("SupplyChainToken") Ownable(msg.sender) {}

    /// @notice Create a new track
    function createTrack(address manufacturer, address distributor, address retailer) external {
        require(nextTrackId < type(uint256).max, "TrackId overflow"); // Fix

        uint256 trackId = ++nextTrackId;
        tracks[trackId] = Track(trackId, manufacturer, distributor, retailer);

        trackRoles[trackId][manufacturer] = Role.Manufacturer;
        trackRoles[trackId][distributor] = Role.Distributor;
        trackRoles[trackId][retailer] = Role.Retailer;

        histories[trackId].push(Status.Created);

        emit TrackCreated(manufacturer, distributor, retailer, trackId);
    }

    /// @notice Update status of a track
    function updateStatus(uint256 trackId, Status newStatus) external {
        require(tracks[trackId].id != 0, "Track not found");
        Role role = trackRoles[trackId][msg.sender];
        require(role != Role.None, "Not authorized");

        Status current = histories[trackId][histories[trackId].length - 1];

        if (current == Status.Created) {
            require(newStatus == Status.Packaged && role == Role.Manufacturer, "Invalid transition");
        } else if (current == Status.Packaged) {
            require(newStatus == Status.Dispatched && role == Role.Distributor, "Invalid transition");
        } else if (current == Status.Dispatched) {
            require(newStatus == Status.Delivered && role == Role.Retailer, "Invalid transition");
        } else {
            revert("Already delivered");
        }

        histories[trackId].push(newStatus);

        rewardBalance[msg.sender] += REWARD_PER_UPDATE;
        _mint(msg.sender, REWARD_PER_UPDATE);

        emit StatusUpdated(trackId, msg.sender, newStatus, block.timestamp);
    }

    /// @notice Get full history of a track
    function getHistory(uint256 trackId) external view returns (Status[] memory) {
        return histories[trackId];
    }

    /// @notice Get accumulated reward balance of a participant
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalance[participant];
    }
}
