// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    
    // Creator address => Influence score
    mapping(address => uint256) public creatorScores;

    // Tier score thresholds
    uint256 public SILVER_THRESHOLD = 1000;
    uint256 public GOLD_THRESHOLD = 5000;
    
    // Reputation Immutable Log: Emitted every time the score is updated
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier
    );

    // Address of the simulated oracle/trusted system
    address public trustedOracle;

    /**
     * @notice Initializes the contract, setting the deployer as both the owner and the initial trusted oracle.
     */
    constructor() Ownable(msg.sender) {
        trustedOracle = msg.sender;
    }

    /**
     * @dev Restricts access to the trusted oracle address.
     */
    modifier onlyOracle() {
        require(msg.sender == trustedOracle, "Caller is not the trusted oracle.");
        _;
    }

    /**
     * @notice Allows the contract owner to change the address of the trusted oracle.
     * @param _newOracle The address of the new oracle.
     */
    function setTrustedOracle(address _newOracle) public onlyOwner {
        trustedOracle = _newOracle;
    }

    /**
     * @notice Updates the creator's influence score.
     * @dev Restricted to calls from the trusted oracle/system.
     * @param creator The address of the creator to update.
     * @param points The points to be added to the score.
     */
    function updateScore(address creator, uint256 points) public onlyOracle {
        uint256 oldScore = creatorScores[creator];
        uint256 newScore = oldScore + points;

        creatorScores[creator] = newScore;
        
        string memory newTier = getTier(newScore);

        emit InfluenceUpdated(creator, newScore, newTier);
    }
    
    /**
     * @notice Returns the influence tier based on the given score.
     * @param score The influence score to evaluate.
     * @return The tier name (e.g., "Gold", "Silver", "Bronze").
     */
    function getTier(uint256 score) public view returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    /**
     * @notice Queries the creator's current influence score and tier.
     * @param creator The creator's address.
     * @return score The current influence score.
     * @return tier The current influence tier.
     */
    function getCreatorStatus(address creator) public view returns (uint256 score, string memory tier) {
        score = creatorScores[creator];
        tier = getTier(score);
    }
}