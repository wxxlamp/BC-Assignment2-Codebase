// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title ReputationManager
 * @dev Manages influence scores and tier system for creators
 * Handles score updates and automatic tier promotions
 * Standalone version without OpenZeppelin dependencies
 */
contract ReputationManager {
    
    // Mapping to store creator addresses to their influence scores
    mapping(address => uint256) public creatorScores;
    
    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 1000;
    
    // Event emitted when influence score is updated
    event InfluenceUpdated(
        address indexed creator, 
        uint256 newScore, 
        string tier
    );
    
    // Address of the InfluencerNFT contract
    address public influencerNFTContract;
    
    // Contract owner
    address public owner;
    
    /**
     * @dev Modifier to restrict function access to owner only
     */
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
    
    /**
     * @dev Constructor sets the deployer as owner
     */
    constructor() {
        owner = msg.sender;
    }
    
    /**
     * @dev Set the InfluencerNFT contract address
     * @param _influencerNFT Address of the InfluencerNFT contract
     */
    function setInfluencerNFTContract(address _influencerNFT) external onlyOwner {
        require(_influencerNFT != address(0), "Invalid contract address");
        influencerNFTContract = _influencerNFT;
    }
    
    /**
     * @dev Update creator's influence score
     * @param creator Address of the creator
     * @param points Points to add to the current score
     */
    function updateScore(address creator, uint256 points) external {
        // In production, add access control to restrict who can call this function
        // For demo purposes, we allow anyone to call this
        
        require(creator != address(0), "Invalid creator address");
        require(points > 0, "Points must be greater than 0");
        
        uint256 currentScore = creatorScores[creator];
        uint256 newScore = currentScore + points;
        
        creatorScores[creator] = newScore;
        
        // Get the tier based on new score
        string memory tier = getTier(newScore);
        
        emit InfluenceUpdated(creator, newScore, tier);
    }
    
    /**
     * @dev Get the tier based on score
     * @param score The influence score
     * @return tier string (Bronze, Silver, Gold)
     */
    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else if (score >= BRONZE_THRESHOLD) {
            return "Bronze";
        } else {
            return "Newcomer";
        }
    }
    
    /**
     * @dev Get creator's current tier
     * @param creator Address of the creator
     * @return tier string
     */
    function getCreatorTier(address creator) external view returns (string memory) {
        return getTier(creatorScores[creator]);
    }
    
    /**
     * @dev Get creator's current score
     * @param creator Address of the creator
     * @return current score
     */
    function getCreatorScore(address creator) external view returns (uint256) {
        return creatorScores[creator];
    }
    
    /**
     * @dev Transfer ownership to new address
     * @param newOwner Address of the new owner
     */
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid new owner address");
        owner = newOwner;
    }
}