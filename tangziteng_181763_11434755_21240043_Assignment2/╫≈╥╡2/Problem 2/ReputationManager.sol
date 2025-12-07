// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";


contract ReputationManager is Ownable {
    
    // Tier Threshold Definitions
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;
    
    //  Creator Score Mapping
    mapping(address => uint256) public creatorScores;

    enum Tier { None, Bronze, Silver, Gold }

    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        Tier newTier,
        uint256 pointsAdded
    );
    
    event TierPromoted(
        address indexed creator,
        Tier oldTier,
        Tier newTier
    );
    
    modifier onlyUpdater() {
        require(msg.sender == owner() || updaters[msg.sender], "Not authorized");
        _;
    }
    
    mapping(address => bool) public updaters;
    
   
    constructor(address initialOwner) Ownable(initialOwner) {
        updaters[msg.sender] = true;
    }
    
    function addUpdater(address updater) external onlyOwner {
        updaters[updater] = true;
    }
    
    function removeUpdater(address updater) external onlyOwner {
        updaters[updater] = false;
    }
    
    //  Update Creator Score
    function updateScore(address creator, uint256 points) external onlyUpdater {
        require(creator != address(0), "Invalid creator address");
        require(points > 0, "Points must be positive");
        
        Tier oldTier = getTier(creator);
        uint256 oldScore = creatorScores[creator];
        
        creatorScores[creator] += points;
        uint256 newScore = creatorScores[creator];
        Tier newTier = getTier(creator);
        
        emit InfluenceUpdated(creator, newScore, newTier, points);
        
        // If tier-up
        if (newTier > oldTier) {
            emit TierPromoted(creator, oldTier, newTier);
        }
    }
    
    // Determine tier based on score
    function getTier(address creator) public view returns (Tier) {
        uint256 score = creatorScores[creator];
        
        if (score >= GOLD_THRESHOLD) {
            return Tier.Gold;
        } else if (score >= SILVER_THRESHOLD) {
            return Tier.Silver;
        } else if (score >= BRONZE_THRESHOLD) {
            return Tier.Bronze;
        } else {
            return Tier.None;
        }
    }
    
    // Get tier 
    function getTierName(address creator) external view returns (string memory) {
        Tier tier = getTier(creator);
        
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        if (tier == Tier.Bronze) return "Bronze";
        return "None";
    }
    
    // Get creator score
    function getScore(address creator) external view returns (uint256) {
        return creatorScores[creator];
    }
    
    // Get scores and tiers for multiple creators
    function getBatchCreatorInfo(address[] calldata creators) 
        external 
        view 
        returns (uint256[] memory scores, string[] memory tierNames) 
    {
        scores = new uint256[](creators.length);
        tierNames = new string[](creators.length);
        
        for (uint256 i = 0; i < creators.length; i++) {
            scores[i] = creatorScores[creators[i]];
            tierNames[i] = this.getTierName(creators[i]);
        }
    }
}