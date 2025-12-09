// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

contract ReputationManager is AccessControl {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant UPDATER_ROLE = keccak256("UPDATER_ROLE");

    mapping(address => uint256) private _scores;

    uint256 public bronzeThreshold; // e.g., 0
    uint256 public silverThreshold; // e.g., 1000
    uint256 public goldThreshold;   // e.g., 5000

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierThresholdsUpdated(uint256 bronze, uint256 silver, uint256 gold);

    constructor(address admin, uint256 bronze, uint256 silver, uint256 gold) {
        require(bronze <= silver && silver <= gold, "Invalid thresholds");
        _grantRole(ADMIN_ROLE, admin);
        _grantRole(UPDATER_ROLE, admin);
        _grantRole(DEFAULT_ADMIN_ROLE, admin);

        bronzeThreshold = bronze;
        silverThreshold = silver;
        goldThreshold = gold;

        emit TierThresholdsUpdated(bronze, silver, gold);
    }

    function setThresholds(uint256 bronze, uint256 silver, uint256 gold) external onlyRole(ADMIN_ROLE) {
        require(bronze <= silver && silver <= gold, "Invalid thresholds");
        bronzeThreshold = bronze;
        silverThreshold = silver;
        goldThreshold = gold;
        emit TierThresholdsUpdated(bronze, silver, gold);
    }

    function getScore(address creator) external view returns (uint256) {
        return _scores[creator];
    }

    function getTier(address creator) public view returns (string memory) {
        uint256 s = _scores[creator];
        if (s >= goldThreshold) return "Gold";
        if (s >= silverThreshold) return "Silver";
        return "Bronze";
    }

    //can only be called by update role, i.e. fantoken.sol. or other authorized systems
    function updateScore(address creator, uint256 points) external onlyRole(UPDATER_ROLE) {
        require(creator != address(0), "Invalid creator");
        uint256 newScore = _scores[creator] + points;
        _scores[creator] = newScore;
        emit InfluenceUpdated(creator, newScore, getTier(creator));
    }
    //can only be called by update role, i.e. fantoken.sol. or other authorized systems
    function decreaseScore(address creator, uint256 points) external onlyRole(UPDATER_ROLE) {
        require(creator != address(0), "Invalid creator");
        uint256 current = _scores[creator];
        uint256 newScore = points > current ? 0 : current - points;
        _scores[creator] = newScore;
        emit InfluenceUpdated(creator, newScore, getTier(creator));
    }
}
