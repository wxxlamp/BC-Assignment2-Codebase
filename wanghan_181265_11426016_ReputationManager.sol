// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

contract ReputationManager is AccessControl {
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");

    mapping(address => uint256) public influenceScore;
    mapping(address => string) public currentTier;

    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 1_000;
    uint256 public constant GOLD_THRESHOLD = 10_000;
    uint256 public constant PLATINUM_THRESHOLD = 100_000;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event OracleAdded(address oracle);
    event OracleRemoved(address oracle);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ORACLE_ROLE, msg.sender);
    }

    function updateScore(address creator, uint256 points) external onlyRole(ORACLE_ROLE) {
        require(points > 0, "Points must be > 0");
        influenceScore[creator] += points;

        string memory newTier = _computeTier(influenceScore[creator]);
        if (keccak256(bytes(currentTier[creator])) != keccak256(bytes(newTier))) {
            currentTier[creator] = newTier;
        }

        emit InfluenceUpdated(creator, influenceScore[creator], newTier);
    }

    function _computeTier(uint256 score) internal pure returns (string memory) {
        if (score >= PLATINUM_THRESHOLD) return "Platinum";
        if (score >= GOLD_THRESHOLD) return "Gold";
        if (score >= SILVER_THRESHOLD) return "Silver";
        if (score >= BRONZE_THRESHOLD) return "Bronze";
        return "Unranked";
    }

    function getScore(address creator) external view returns (uint256) {
        return influenceScore[creator];
    }

    function getTier(address creator) external view returns (string memory) {
        return bytes(currentTier[creator]).length > 0 ? currentTier[creator] : _computeTier(influenceScore[creator]);
    }

    // Admin functions
    function addOracle(address oracle) external onlyRole(DEFAULT_ADMIN_ROLE) {
        grantRole(ORACLE_ROLE, oracle);
        emit OracleAdded(oracle);
    }

    function removeOracle(address oracle) external onlyRole(DEFAULT_ADMIN_ROLE) {
        revokeRole(ORACLE_ROLE, oracle);
        emit OracleRemoved(oracle);
    }
}