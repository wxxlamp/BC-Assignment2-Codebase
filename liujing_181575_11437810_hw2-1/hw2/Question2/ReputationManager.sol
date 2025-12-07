// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title ReputationManager
 * @dev Manages on-chain influence scores and automatic tier assignment for creators.
 *      Scores are updated by authorized entities (owner or future oracles).
 */
import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    // Tier thresholds (configurable in future via setters)
    uint256 public constant SILVER_THRESHOLD = 100;
    uint256 public constant GOLD_THRESHOLD = 500;

    // Storage
    mapping(address => uint256) public influenceScores;
    mapping(address => string) public tiers;

    // Events
    event InfluenceUpdated(
        address indexed creator,
        uint256 previousScore,
        uint256 newScore,
        string newTier
    );

    /**
     * @dev Initializes owner as deployer.
     */
    constructor() {}

    /**
     * @notice Increases a creator's influence score and updates their tier.
     * @param creator The address of the influencer.
     * @param points Number of points to add (must be > 0).
     * @dev Only callable by owner (or oracle in extended version).
     */
    function updateScore(address creator, uint256 points) external onlyOwner {
        require(points > 0, "ReputationManager: Points must be positive");
        require(creator != address(0), "ReputationManager: Invalid creator address");

        uint256 oldScore = influenceScores[creator];
        uint256 newScore = oldScore + points;
        influenceScores[creator] = newScore;

        string memory newTier = _computeTier(newScore);
        tiers[creator] = newTier;

        emit InfluenceUpdated(creator, oldScore, newScore, newTier);
    }

    /**
     * @dev Computes tier based on current score.
     */
    function _computeTier(uint256 score) internal pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    /**
     * @notice Allows owner to adjust thresholds in the future (optional upgradeability).
     */
    // function setThresholds(uint256 silver, uint256 gold) external onlyOwner {
    //     require(silver < gold, "Invalid thresholds");
    //     SILVER_THRESHOLD = silver; // Would require making them non-constant
    //     GOLD_THRESHOLD = gold;
    // }
}