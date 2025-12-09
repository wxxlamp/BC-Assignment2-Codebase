// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ReputationManager
 * @dev Manages the dynamic influence score and tier system for creators.
 */
contract ReputationManager is Ownable {

    // Tier thresholds: score needed to reach the tier
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 1500;

    // Mapping from creator address to their current influence score
    mapping(address => uint256) private creatorScores;

    // FIX: Initialize Ownable base contract, setting the deployer as the owner.
    constructor() Ownable(msg.sender) {
        // Initialization complete
    }

    // --- Events ---

    /**
     * @dev Emitted every time a creator's influence score is updated.
     * This forms the Reputation Immutable Log.
     */
    event InfluenceUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string tier
    );

    // --- Functions for Oracles/System Integration ---

    /**
     * @dev Updates a creator's score by adding a certain number of points.
     * Restricted to the contract owner (simulating a verified system/oracle).
     * @param creator The address of the creator to update.
     * @param points The positive points to add to the score.
     */
    function updateScore(address creator, uint256 points) external onlyOwner {
        require(points > 0, "ReputationManager: Points must be positive");

        uint256 oldScore = creatorScores[creator];
        uint256 newScore = oldScore + points;
        creatorScores[creator] = newScore;

        // Calculate the new tier and log the immutable event
        string memory currentTier = _computeTier(newScore);
        emit InfluenceUpdated(creator, oldScore, newScore, currentTier);
    }

    // --- View Functions ---

    /**
     * @dev Public getter for a creator's current influence score.
     */
    function getScore(address creator) external view returns (uint256) {
        return creatorScores[creator];
    }

    /**
     * @dev Computes and returns the current influence tier for a creator.
     */
    function getTier(address creator) external view returns (string memory) {
        return _computeTier(creatorScores[creator]);
    }

    // --- Internal Logic ---

    /**
     * @dev Internal function to compute the tier based on a given score.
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
}