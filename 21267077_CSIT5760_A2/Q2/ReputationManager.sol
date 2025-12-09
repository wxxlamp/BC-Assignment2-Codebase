// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/math/SafeCast.sol";

contract ReputationManager is AccessControl {
    using SafeCast for uint256;

    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");
    bytes32 public constant SYSTEM_ROLE = keccak256("SYSTEM_ROLE");

    // creator -> influence score
    mapping(address => uint256) private _scores;

    // Tier thresholds (editable via governance)
    uint256 public bronzeThreshold; // >= 0 by default
    uint256 public silverThreshold; // e.g., 1000
    uint256 public goldThreshold;   // e.g., 5000

    event InfluenceUpdated(address indexed creator, uint256 newScore, string newTier, uint256 delta);
    event TierThresholdsUpdated(uint256 bronze, uint256 silver, uint256 gold);

    constructor(address admin, uint256 bronze, uint256 silver, uint256 gold) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(SYSTEM_ROLE, admin);
        bronzeThreshold = bronze;
        silverThreshold = silver;
        goldThreshold = gold;
        emit TierThresholdsUpdated(bronze, silver, gold);
    }

    // External view APIs
    function scoreOf(address creator) external view returns (uint256) {
        return _scores[creator];
    }

    function tierOf(address creator) external view returns (string memory) {
        uint256 s = _scores[creator];
        if (s >= goldThreshold) return "Gold";
        if (s >= silverThreshold) return "Silver";
        if (s >= bronzeThreshold) return "Bronze";
        return "Unranked";
    }

    // Controlled score updates (oracles/system only)
    function updateScore(address creator, uint256 points) external onlyRole(ORACLE_ROLE) {
        _applyPoints(creator, points);
    }

    // System-initiated boosts (e.g., donations, purchases)
    function systemBoost(address creator, uint256 points) external onlyRole(SYSTEM_ROLE) {
        _applyPoints(creator, points);
    }

    // Batch update to save gas in indexer syncs
    function batchUpdate(address[] calldata creators, uint256[] calldata points) external onlyRole(ORACLE_ROLE) {
        uint256 len = creators.length;
        require(len == points.length, "Length mismatch");
        for (uint256 i; i < len; ) {
            _applyPoints(creators[i], points[i]);
            unchecked { ++i; }
        }
    }

    // Governance for thresholds
    function setThresholds(uint256 bronze, uint256 silver, uint256 gold) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(bronze <= silver && silver <= gold, "Invalid thresholds");
        bronzeThreshold = bronze;
        silverThreshold = silver;
        goldThreshold = gold;
        emit TierThresholdsUpdated(bronze, silver, gold);
    }

    // Internal scoring logic
    function _applyPoints(address creator, uint256 points) internal {
        uint256 oldScore = _scores[creator];
        uint256 newScore = oldScore + points;
        _scores[creator] = newScore;

        string memory newTier;
        if (newScore >= goldThreshold) newTier = "Gold";
        else if (newScore >= silverThreshold) newTier = "Silver";
        else if (newScore >= bronzeThreshold) newTier = "Bronze";
        else newTier = "Unranked";

        emit InfluenceUpdated(creator, newScore, newTier, points);
    }
}
