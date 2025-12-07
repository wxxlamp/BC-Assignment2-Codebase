// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title IInfluencerNFT
 * @dev Interface to interact with InfluencerNFT contract
 */
interface IInfluencerNFT {
    function influencers(uint256 tokenId) external view returns (
        string memory name,
        string memory category,
        string memory avatarURI,
        uint256 reputationScore,
        uint256 endorsementCount,
        uint256 contentQualityScore,
        uint256 engagementScore,
        bool isActive,
        uint256 registrationTime
    );
    function incrementEndorsementCount(uint256 tokenId) external;
    function updateReputationScore(uint256 tokenId, uint256 newScore, string memory reason) external;
    function updateContentQuality(uint256 tokenId, uint256 score) external;
    function updateEngagementScore(uint256 tokenId, uint256 score) external;
    function isInfluencerActive(uint256 tokenId) external view returns (bool);
    function getTotalInfluencers() external view returns (uint256);
    function influencerTokenId(address influencer) external view returns (uint256);
}

/**
 * @title ReputationManager
 * @dev Handles influence score updates, tier promotion, and endorsement logic
 */
contract ReputationManager is Ownable {

    IInfluencerNFT public influencerNFT;

    // Score calculation weights
    uint256 public constant ENDORSEMENT_WEIGHT = 10;
    uint256 public constant CONTENT_WEIGHT = 5; // Divided by 10 in calculation (0.5)
    uint256 public constant ENGAGEMENT_WEIGHT = 3; // Divided by 10 in calculation (0.3)
    uint256 public constant MAX_REPUTATION_SCORE = 1000;

    // Mapping to track endorsements between influencers
    mapping(uint256 => mapping(uint256 => bool)) public endorsements;

    // Events
    event EndorsementGiven(
        uint256 indexed fromTokenId, 
        uint256 indexed toTokenId,
        uint256 timestamp
    );
    event ContentQualityUpdated(
        uint256 indexed tokenId, 
        uint256 oldScore,
        uint256 newScore,
        uint256 timestamp
    );
    event EngagementScoreUpdated(
        uint256 indexed tokenId, 
        uint256 oldScore,
        uint256 newScore,
        uint256 timestamp
    );

    constructor(address _influencerNFT) Ownable(msg.sender) {
        require(_influencerNFT != address(0), "Invalid NFT contract address");
        influencerNFT = IInfluencerNFT(_influencerNFT);
    }

    /**
     * @dev Update InfluencerNFT contract address (only owner)
     */
    function setInfluencerNFT(address _influencerNFT) external onlyOwner {
        require(_influencerNFT != address(0), "Invalid address");
        influencerNFT = IInfluencerNFT(_influencerNFT);
    }

    /**
     * @dev Endorse another influencer
     * @param _toTokenId Token ID of influencer to endorse
     */
    function endorseInfluencer(uint256 _toTokenId) external {
        uint256 fromTokenId = influencerNFT.influencerTokenId(msg.sender);
        require(fromTokenId != 0, "Must be registered influencer");
        require(_toTokenId != 0 && _toTokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(fromTokenId != _toTokenId, "Cannot endorse yourself");
        require(!endorsements[fromTokenId][_toTokenId], "Already endorsed");
        require(influencerNFT.isInfluencerActive(fromTokenId), "Endorser must be active");
        require(influencerNFT.isInfluencerActive(_toTokenId), "Endorsee must be active");

        // Record endorsement
        endorsements[fromTokenId][_toTokenId] = true;
        
        // Increment endorsement count in NFT contract
        influencerNFT.incrementEndorsementCount(_toTokenId);
        
        // Recalculate and update reputation score
        _calculateAndUpdateScore(_toTokenId, "Endorsement received");

        emit EndorsementGiven(fromTokenId, _toTokenId, block.timestamp);
    }

    /**
     * @dev Update content quality score (only owner or automated oracle)
     * @param _tokenId Token ID
     * @param _score New content quality score (0-100)
     */
    function setContentQuality(uint256 _tokenId, uint256 _score) external onlyOwner {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(_score <= 100, "Score must be 0-100");
        
        (, , , , , uint256 oldContentScore, , , ) = influencerNFT.influencers(_tokenId);
        
        // Update in NFT contract
        influencerNFT.updateContentQuality(_tokenId, _score);
        
        // Recalculate reputation
        _calculateAndUpdateScore(_tokenId, "Content quality updated");

        emit ContentQualityUpdated(_tokenId, oldContentScore, _score, block.timestamp);
    }

    /**
     * @dev Update engagement score (only owner or automated oracle)
     * @param _tokenId Token ID
     * @param _score New engagement score (0-100)
     */
    function setEngagementScore(uint256 _tokenId, uint256 _score) external onlyOwner {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(_score <= 100, "Score must be 0-100");
        
        (, , , , , , uint256 oldEngagementScore, , ) = influencerNFT.influencers(_tokenId);
        
        // Update in NFT contract
        influencerNFT.updateEngagementScore(_tokenId, _score);
        
        // Recalculate reputation
        _calculateAndUpdateScore(_tokenId, "Engagement score updated");

        emit EngagementScoreUpdated(_tokenId, oldEngagementScore, _score, block.timestamp);
    }

    /**
     * @dev Simulate social interaction boost (for testing/demo purposes)
     * @param _tokenId Token ID
     * @param _engagementBoost Additional engagement points (0-20)
     */
    function simulateSocialInteraction(uint256 _tokenId, uint256 _engagementBoost) external {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(_engagementBoost <= 20, "Boost too high");
        
        (, , , , , , uint256 currentEngagement, , ) = influencerNFT.influencers(_tokenId);
        
        uint256 newEngagement = currentEngagement + _engagementBoost;
        if (newEngagement > 100) {
            newEngagement = 100;
        }
        
        influencerNFT.updateEngagementScore(_tokenId, newEngagement);
        _calculateAndUpdateScore(_tokenId, "Social interaction boost");
    }

    /**
     * @dev Internal function to calculate and update reputation score
     * @param _tokenId Token ID
     * @param _reason Reason for update (logged in event)
     */
    function _calculateAndUpdateScore(uint256 _tokenId, string memory _reason) internal {
        (
            ,
            ,
            ,
            ,
            uint256 endorsementCount,
            uint256 contentQualityScore,
            uint256 engagementScore,
            ,
        ) = influencerNFT.influencers(_tokenId);
        
        // Formula: (endorsements × 10) + (contentQuality × 0.5) + (engagement × 0.3)
        uint256 endorsementScore = endorsementCount * ENDORSEMENT_WEIGHT;
        uint256 contentScore = contentQualityScore * CONTENT_WEIGHT / 10;
        uint256 engagementScoreWeighted = engagementScore * ENGAGEMENT_WEIGHT / 10;
        
        uint256 totalScore = endorsementScore + contentScore + engagementScoreWeighted;
        
        // Cap at maximum score
        if (totalScore > MAX_REPUTATION_SCORE) {
            totalScore = MAX_REPUTATION_SCORE;
        }
        
        // Update in NFT contract (will emit events and check tier promotion)
        influencerNFT.updateReputationScore(_tokenId, totalScore, _reason);
    }

    /**
     * @dev Check if an endorsement exists
     */
    function hasEndorsed(uint256 _fromTokenId, uint256 _toTokenId) external view returns (bool) {
        return endorsements[_fromTokenId][_toTokenId];
    }

    /**
     * @dev Get current reputation score calculation breakdown
     */
    function getScoreBreakdown(uint256 _tokenId) external view returns (
        uint256 endorsementPoints,
        uint256 contentPoints,
        uint256 engagementPoints,
        uint256 totalScore
    ) {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        
        (
            ,
            ,
            ,
            ,
            uint256 endorsementCount,
            uint256 contentQualityScore,
            uint256 engagementScore,
            ,
        ) = influencerNFT.influencers(_tokenId);
        
        endorsementPoints = endorsementCount * ENDORSEMENT_WEIGHT;
        contentPoints = contentQualityScore * CONTENT_WEIGHT / 10;
        engagementPoints = engagementScore * ENGAGEMENT_WEIGHT / 10;
        totalScore = endorsementPoints + contentPoints + engagementPoints;
        
        if (totalScore > MAX_REPUTATION_SCORE) {
            totalScore = MAX_REPUTATION_SCORE;
        }
        
        return (endorsementPoints, contentPoints, engagementPoints, totalScore);
    }
}
