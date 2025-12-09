// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract ReputationManager {
    // Mapping to store influence scores for each creator
    mapping(address => uint256) public influenceScores;
    
    // Tier thresholds for influence scores
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 1000;
    
    // Event emitted when a creator's influence score is updated
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier
    );
    
    // Event emitted when a creator advances to a higher tier
    event TierPromoted(
        address indexed creator,
        string oldTier,
        string newTier
    );
    
    // Address of the InfluencerNFT contract that can update scores
    address public influencerNFTContract;
    
    // Address of the contract initializer
    address public initializer;
    
    // Modifier to restrict access to only the InfluencerNFT contract
    modifier onlyInfluencerNFT() {
        require(msg.sender == influencerNFTContract, "Only InfluencerNFT can call");
        _;
    }
    
    // Modifier to restrict access to only the initializer
    modifier onlyInitializer() {
        require(msg.sender == initializer, "Only initializer can call");
        _;
    }
    
    constructor() {
        initializer = msg.sender;
    }
    
    // Set the address of the InfluencerNFT contract
    function setInfluencerNFTContract(address _contract) external onlyInitializer {
        influencerNFTContract = _contract;
    }
    
    // Determine the tier based on the influence score
    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) return "Gold";
        if (score >= SILVER_THRESHOLD) return "Silver";
        if (score >= BRONZE_THRESHOLD) return "Bronze";
        return "Newcomer";
    }
    
    // Update the influence score for a creator (only callable by InfluencerNFT)
    function updateScore(address creator, uint256 points) external onlyInfluencerNFT {
        uint256 oldScore = influenceScores[creator];
        string memory oldTier = getTier(oldScore);
        
        // Increase the creator's influence score
        influenceScores[creator] += points;
        uint256 newScore = influenceScores[creator];
        string memory newTier = getTier(newScore);
        
        // Emit event for score update
        emit InfluenceUpdated(creator, newScore, newTier);
        
        // Check if tier has changed and emit promotion event if so
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierPromoted(creator, oldTier, newTier);
        }
    }
    
    // Get the current score and tier for a creator
    function getCreatorStats(address creator) external view returns (uint256 score, string memory tier) {
        score = influenceScores[creator];
        tier = getTier(score);
    }
}