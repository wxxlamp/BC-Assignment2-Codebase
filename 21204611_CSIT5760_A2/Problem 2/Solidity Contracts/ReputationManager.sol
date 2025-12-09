// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ReputationManager
 * @dev Contract for managing creator influence scores and tier system
 * @notice Handles influence score updates, tier calculations, and interaction rewards
 */
contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;
    
    // Store influence scores for all creators
    mapping(address => uint256) public influenceScores;
    
    // Tier threshold constants
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 1000;
    
    // Interaction type reward points
    uint256 public constant LIKE_POINTS = 10;
    uint256 public constant SHARE_POINTS = 25;
    uint256 public constant DONATION_POINTS = 50;
    
    // Authorized oracle addresses (for verifying real interactions in production)
    mapping(address => bool) public authorizedOracles;
    
    /**
     * @dev Emitted when a creator's influence is updated
     * @param creator Creator address
     * @param oldScore Previous score
     * @param newScore New score
     * @param oldTier Previous tier
     * @param newTier New tier
     * @param interactionType Type of interaction
     */
    event InfluenceUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string oldTier,
        string newTier,
        string interactionType
    );
    
    /**
     * @dev Emitted when oracle authorization status changes
     * @param oracleAddress Oracle address
     * @param isAuthorized Whether the address is authorized
     */
    event OracleAuthorizationChanged(
        address indexed oracleAddress,
        bool isAuthorized
    );
    
    /**
     * @dev Constructor
     * @param _nftAddress InfluencerNFT contract address
     */
    constructor(address _nftAddress) {
        require(_nftAddress != address(0), "ReputationManager: Invalid NFT address");
        influencerNFT = InfluencerNFT(_nftAddress);
        
        // Contract deployer is automatically authorized as oracle
        authorizedOracles[msg.sender] = true;
    }
    
    /**
     * @dev Update creator influence score (can only be called by authorized addresses)
     * @param creator Creator address
     * @param points Points to add
     * @param interactionType Interaction type (for event logging)
     */
    function updateScore(
        address creator,
        uint256 points,
        string memory interactionType
    ) external onlyAuthorized {
        require(creator != address(0), "ReputationManager: Invalid creator address");
        require(points > 0, "ReputationManager: Points must be positive");
        
        uint256 oldScore = influenceScores[creator];
        uint256 newScore = oldScore + points;
        
        // Get previous tier
        string memory oldTier = calculateTier(oldScore);
        
        // Update score
        influenceScores[creator] = newScore;
        
        // Calculate new tier
        string memory newTier = calculateTier(newScore);
        
        // Get creator's tokenId
        uint256 tokenId = influencerNFT.getTokenIdByCreator(creator);
        
        // If creator has registered NFT, update tier and score in NFT
        if (tokenId != 0) {
            influencerNFT.updateTierAndScore(tokenId, newTier, newScore);
        }
        
        // Emit influence update event
        emit InfluenceUpdated(creator, oldScore, newScore, oldTier, newTier, interactionType);
    }
    
    /**
     * @dev Simulate different types of social interactions
     * @param creator Creator address
     * @param interactionType Interaction type ("like", "share", "donation")
     */
    function simulateInteraction(address creator, string memory interactionType) external onlyAuthorized {
        uint256 points = 0;
        
        // Assign points based on interaction type
        if (keccak256(abi.encodePacked(interactionType)) == keccak256(abi.encodePacked("like"))) {
            points = LIKE_POINTS;
        } else if (keccak256(abi.encodePacked(interactionType)) == keccak256(abi.encodePacked("share"))) {
            points = SHARE_POINTS;
        } else if (keccak256(abi.encodePacked(interactionType)) == keccak256(abi.encodePacked("donation"))) {
            points = DONATION_POINTS;
        } else {
            revert("ReputationManager: Unknown interaction type");
        }
        
        updateScore(creator, points, interactionType);
    }
    
    /**
     * @dev Calculate tier based on score
     * @param score Influence score
     * @return Corresponding tier string
     */
    function calculateTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }
    
    /**
     * @dev Get creator's influence information
     * @param creator Creator address
     * @return score Current score
     * @return tier Current tier
     * @return tokenId Associated NFT tokenId
     */
    function getInfluenceInfo(address creator) external view returns (uint256 score, string memory tier, uint256 tokenId) {
        score = influenceScores[creator];
        tier = calculateTier(score);
        tokenId = influencerNFT.getTokenIdByCreator(creator);
        return (score, tier, tokenId);
    }
    
    /**
     * @dev Authorize or deauthorize oracle address (can only be called by owner)
     * @param oracleAddress Oracle address
     * @param isAuthorized Whether to authorize
     */
    function setOracleAuthorization(address oracleAddress, bool isAuthorized) external onlyOwner {
        require(oracleAddress != address(0), "ReputationManager: Invalid oracle address");
        authorizedOracles[oracleAddress] = isAuthorized;
        emit OracleAuthorizationChanged(oracleAddress, isAuthorized);
    }
    
    /**
     * @dev Modifier: only allow authorized addresses to call
     */
    modifier onlyAuthorized() {
        require(authorizedOracles[msg.sender] || msg.sender == owner(), "ReputationManager: Not authorized");
        _;
    }
}