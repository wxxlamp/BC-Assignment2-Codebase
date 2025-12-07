// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title ReputationManager
 * @notice Manages influence scores and tiers
 */
contract ReputationManager is AccessControl {
    // Role for addresses authorized to update scores
    bytes32 public constant OPERATOR_ROLE = keccak256("OPERATOR_ROLE");

    // Mapping from creator address to their influence score
    mapping(address => uint256) public scores;

    // Tier thresholds
    uint256 public bronzeThreshold;
    uint256 public silverThreshold;
    uint256 public goldThreshold;
    // TODO: Consider making thresholds configurable per deployment

    // Events
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        address indexed updater,
        uint256 delta
    );
    
    event TierChanged(
        address indexed creator,
        string oldTier,
        string newTier
    );
    
    event ThresholdsUpdated(
        uint256 bronze,
        uint256 silver,
        uint256 gold
    );

    /**
     * @notice Constructor
     */
    constructor() {
        // Set default thresholds
        bronzeThreshold = 100;
        silverThreshold = 500;
        goldThreshold = 1000;

        // Grant both admin and operator roles to deployer
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(OPERATOR_ROLE, msg.sender);
    }

    /**
     * @notice Update influence score
     * @param creator Creator address
     * @param points Points to add
     */
    function updateScore(address creator, uint256 points) external onlyRole(OPERATOR_ROLE) {
        // Get old tier before update
        string memory oldTier = getTier(creator);
        
        // Update score
        uint256 oldScore = scores[creator];
        uint256 newScore = oldScore + points;
        scores[creator] = newScore;

        // Emit influence updated event
        emit InfluenceUpdated(creator, newScore, msg.sender, points);

        // Check if tier changed
        string memory newTier = getTier(creator);
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierChanged(creator, oldTier, newTier);
        }
    }

    /**
     * @notice Get influence score
     * @param creator Creator address
     * @return Current score
     */
    function getScore(address creator) external view returns (uint256) {
        return scores[creator];
    }

    /**
     * @notice Get tier for creator
     * @param creator Creator address
     * @return Tier string
     */
    function getTier(address creator) public view returns (string memory) {
        return _calculateTier(scores[creator]);
    }

    /**
     * @notice Set tier thresholds
     * @param bronze Bronze threshold
     * @param silver Silver threshold
     * @param gold Gold threshold
     */
    function setThresholds(
        uint256 bronze,
        uint256 silver,
        uint256 gold
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(bronze < silver, "Bronze threshold must be less than Silver");
        require(silver < gold, "Silver threshold must be less than Gold");

        bronzeThreshold = bronze;
        silverThreshold = silver;
        goldThreshold = gold;

        emit ThresholdsUpdated(bronze, silver, gold);
    }

    /**
     * @dev Calculate tier from score
     */
    function _calculateTier(uint256 score) internal view returns (string memory) {
        if (score >= goldThreshold) {
            return "Gold";
        } else if (score >= silverThreshold) {
            return "Silver";
        } else if (score >= bronzeThreshold) {
            return "Bronze";
        } else {
            return "Newbie";
        }
    }
}
