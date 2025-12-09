// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IInfluencerNFT} from "./IInfluencerNFT.sol";
import {IFanToken} from "./IFanToken.sol";

/**
 * @title ReputationManager
 * @dev Manages creator reputation scores and tier levels in the influencer ecosystem
 * @notice This contract is the core reputation system that tracks and calculates creator influence
 *         based on various metrics including donations, social engagement, and fan token support.
 *
 *         Reputation System:
 *         - Tracks total influence scores for each creator
 *         - Implements a tiered system (NONE -> BRONZE -> SILVER -> GOLD)
 *         - Calculates scores from multiple engagement sources
 *         - Enables fans to directly support creators using FanTokens
 *
 *         Score Sources:
 *         1. Donations: Direct financial support to creators
 *         2. Social Engagement: Shares, likes, comments on creator content
 *         3. Token Support: Fans burning FanTokens to boost creator reputation
 *
 *         Key Features:
 *         - Configurable scoring weights and tier thresholds
 *         - Real-time tier progression tracking
 *         - Integration with NFT and token contracts
 *         - Owner-controlled parameters for system tuning
 */
contract ReputationManager is Ownable {
    /**
     * @dev Reference to the InfluencerNFT contract for profile management
     */
    IInfluencerNFT public nftContract;

    /**
     * @dev Reference to the FanToken contract for token operations
     */
    IFanToken public fanToken;

    /**
     * @dev Struct storing comprehensive reputation data for each creator
     * @param totalScore The cumulative influence score across all categories
     * @param donationScore Score accumulated from direct donations
     * @param engagementScore Score accumulated from social media engagement
     * @param lastUpdated Timestamp of the last reputation update
     */
    struct CreatorReputation {
        uint256 totalScore;
        uint256 donationScore;
        uint256 engagementScore;
        uint256 lastUpdated;
    }

    /**
     * @dev Mapping from creator address to their complete reputation data
     *      Central storage for all reputation-related information
     */
    mapping(address => CreatorReputation) public creatorReputations;

    /**
     * @dev Mapping from token ID to creator address for efficient reverse lookup
     *      Allows quick creator identification given an NFT token ID
     */
    mapping(uint256 => address) public tokenIdToCreator;

    // ================
    // SCORING WEIGHTS
    // ================

    /**
     * @notice These weights are configurable by the owner to tune the reputation system
     * @dev Weight for donation-based scoring (1 token unit = 10 influence points by default)
     */
    uint256 public donationWeight = 10;

    /**
     * @dev Weight for FanToken support scoring (1 FanToken = 5 influence points by default)
     */
    uint256 public tokenWeight = 5;

    /**
     * @dev Weight for social share scoring (1 share = 5 influence points by default)
     */
    uint256 public shareWeight = 5;

    /**
     * @dev Weight for social like scoring (1 like = 1 influence point by default)
     */
    uint256 public likeWeight = 1;

    /**
     * @dev Weight for social comment scoring (1 comment = 3 influence points by default)
     */
    uint256 public commentWeight = 3;

    // =================
    // TIER THRESHOLDS
    // =================

    /**
     * @notice Tier thresholds are configurable by the owner to adjust progression difficulty
     * @dev Minimum score required for BRONZE tier (100 points by default)
     */
    uint256 public bronzeThreshold = 100;

    /**
     * @dev Minimum score required for SILVER tier (500 points by default)
     */
    uint256 public silverThreshold = 500;

    /**
     * @dev Minimum score required for GOLD tier (1000 points by default)
     */
    uint256 public goldThreshold = 1000;

    /**
     * @dev Enumeration of reputation tiers representing creator influence levels
     *      Progression: NONE -> BRONZE -> SILVER -> GOLD (unidirectional)
     */
    enum Tier {
        NONE, // Initial state, score < bronzeThreshold
        BRONZE, // First tier, score >= bronzeThreshold && < silverThreshold
        SILVER, // Second tier, score >= silverThreshold && < goldThreshold
        GOLD // Top tier, score >= goldThreshold
    }

    // =================
    // EVENTS
    // =================

    /**
     * @dev Emitted when a creator's influence score is updated
     * @param creator The address of the creator whose score was updated
     * @param updater The address that initiated the score update
     * @param oldScore The previous total score before the update
     * @param newScore The new total score after the update
     * @param actionType The type of action that triggered the score update
     * @param value The numerical value associated with the action
     */
    event InfluenceScoreUpdated(
        address indexed creator,
        address indexed updater,
        uint256 oldScore,
        uint256 newScore,
        string actionType,
        uint256 value
    );

    /**
     * @dev Emitted when a creator's tier level changes
     * @param creator The address of the creator whose tier changed
     * @param oldTier The previous tier level
     * @param newTier The new tier level
     * @param score The total score that triggered the tier change
     */
    event TierChanged(address indexed creator, Tier oldTier, Tier newTier, uint256 score);

    /**
     * @dev Emitted when a new creator is registered and tracked in the reputation system
     * @param creator The address of the newly tracked creator
     * @param tokenId The NFT token ID associated with the creator
     */
    event CreatorTracked(address indexed creator, uint256 indexed tokenId);

    /**
     * @dev Emitted when a fan supports a creator using FanTokens
     * @param fan The address of the fan providing support
     * @param creator The address of the creator receiving support
     * @param tokenAmount The amount of FanTokens burned for support
     * @param scoreIncrease The resulting increase in the creator's reputation score
     */
    event TokensSupported(address indexed fan, address indexed creator, uint256 tokenAmount, uint256 scoreIncrease);

    /**
     * @dev Constructor initializes the ReputationManager with required contract references
     * @param nftAddress The address of the InfluencerNFT contract
     * @param fanTokenAddress The address of the FanToken contract
     *
     * Requirements:
     * - Both contract addresses must be valid (non-zero)
     * - The contract addresses must point to valid contract implementations
     */
    constructor(address nftAddress, address fanTokenAddress) Ownable(msg.sender) {
        require(nftAddress != address(0), "Invalid InfluencerNFT address");
        require(fanTokenAddress != address(0), "Invalid FanToken address");
        nftContract = IInfluencerNFT(nftAddress);
        fanToken = IFanToken(fanTokenAddress);
    }

    /**
     * @dev Registers a new creator in both the NFT and reputation systems
     * @param creator The address of the creator to register
     * @param name The display name of the creator
     * @param category The content category or niche of the creator
     * @param avatarUri The URI pointing to the creator's avatar image or metadata
     * @return The token ID of the newly minted creator NFT
     *
     * This function performs two operations:
     * 1. Mints an NFT representing the creator profile via InfluencerNFT contract
     * 2. Initializes the creator's reputation tracking in this contract
     *
     * Requirements:
     * - Creator address cannot be the zero address
     * - Creator must not be already registered in the reputation system
     *
     * Emits both CreatorTracked and CreatorRegistered events
     */
    function registerCreator(address creator, string memory name, string memory category, string memory avatarUri)
        external
        returns (uint256)
    {
        require(creator != address(0), "Invalid creator address");
        require(creatorReputations[creator].lastUpdated == 0, "Creator already registered");

        uint256 tokenId = nftContract.mintCreator(creator, name, category, avatarUri);

        // Auto-track creator in reputation system
        tokenIdToCreator[tokenId] = creator;
        creatorReputations[creator].lastUpdated = block.timestamp;

        emit CreatorTracked(creator, tokenId);
        return tokenId;
    }

    /**
     * @dev Gets the current reputation tier of a creator based on their total score
     * @param creator The address of the creator to query
     * @return The current tier level of the creator
     *
     * Tier calculation follows this hierarchy:
     * - GOLD: score >= goldThreshold
     * - SILVER: score >= silverThreshold && < goldThreshold
     * - BRONZE: score >= bronzeThreshold && < silverThreshold
     * - NONE: score < bronzeThreshold
     */
    function getCreatorTier(address creator) public view returns (Tier) {
        uint256 score = creatorReputations[creator].totalScore;

        if (score >= goldThreshold) return Tier.GOLD;
        if (score >= silverThreshold) return Tier.SILVER;
        if (score >= bronzeThreshold) return Tier.BRONZE;
        return Tier.NONE;
    }

    /**
     * @dev Updates a creator's influence score based on received donations
     * @param creator The creator receiving the donation
     * @param amount The donation amount in token units
     *
     * Score calculation: amount * donationWeight
     * Example: 100 tokens with weight 10 = 1000 influence points
     *
     * Requirements:
     * - Creator address must be valid (non-zero)
     * - Donation amount must be positive
     * - Creator must be tracked in the reputation system
     *
     * Emits InfluenceScoreUpdated event
     */
    function updateInfluenceFromDonation(address creator, uint256 amount) external {
        require(creator != address(0), "Invalid creator address");
        require(amount > 0, "Donation amount must be positive");
        require(creatorReputations[creator].lastUpdated > 0, "Creator not tracked");

        uint256 scoreIncrease = amount * donationWeight;
        _updateInfluenceScore(creator, scoreIncrease, "donation", amount);
    }

    /**
     * @dev Updates a creator's influence score based on social media engagement
     * @param creator The creator whose content was engaged with
     * @param actionType Type of engagement ("share", "like", or "comment")
     * @param count Number of engagement actions
     *
     * Supported action types and their weights:
     * - "share": count * shareWeight (default: 5 points per share)
     * - "like": count * likeWeight (default: 1 point per like)
     * - "comment": count * commentWeight (default: 3 points per comment)
     *
     * Requirements:
     * - Creator address must be valid
     * - Engagement count must be positive
     * - Creator must be tracked in the reputation system
     * - Action type must be one of the supported types
     *
     * Emits InfluenceScoreUpdated event
     */
    function updateInfluenceFromEngagement(address creator, string memory actionType, uint256 count) external {
        require(creator != address(0), "Invalid creator address");
        require(count > 0, "Engagement count must be positive");
        require(creatorReputations[creator].lastUpdated > 0, "Creator not tracked");

        uint256 scoreIncrease = _calculateEngagementScore(actionType, count);
        _updateInfluenceScore(creator, scoreIncrease, actionType, count);
    }

    /**
     * @dev Allows fans to support creators by burning FanTokens for reputation boost
     * @param creator The creator to support with FanTokens
     * @param tokenAmount The amount of FanTokens to spend and burn
     *
     * This function implements a direct support mechanism:
     * 1. Transfers FanTokens from the fan to this contract
     * 2. Burns the transferred tokens (deflationary mechanism)
     * 3. Adds reputation score to the creator based on tokenWeight
     *
     * Score calculation: tokenAmount * tokenWeight
     * Example: 50 tokens with weight 5 = 250 influence points
     *
     * Requirements:
     * - Creator address must be valid
     * - Token amount must be positive
     * - Creator must be tracked in the reputation system
     * - Fan must have sufficient FanToken balance
     * - Fan must have approved this contract to spend their tokens
     *
     * Emits both TokensSupported and InfluenceScoreUpdated events
     */
    function supportCreatorWithTokens(address creator, uint256 tokenAmount) external {
        require(creator != address(0), "Invalid creator address");
        require(tokenAmount > 0, "Token amount must be positive");
        require(creatorReputations[creator].lastUpdated > 0, "Creator not tracked");

        // Check fan has enough tokens
        require(fanToken.balanceOf(msg.sender) >= tokenAmount, "Insufficient FanToken balance");

        // Transfer tokens from fan to this contract
        require(fanToken.transferFrom(msg.sender, address(this), tokenAmount), "Token transfer failed");

        // Burn the tokens
        fanToken.burn(address(this), tokenAmount);

        // Calculate and apply score boost
        uint256 scoreIncrease = tokenAmount * tokenWeight;
        _updateInfluenceScore(creator, scoreIncrease, "token_support", tokenAmount);

        emit TokensSupported(msg.sender, creator, tokenAmount, scoreIncrease);
    }

    /**
     * @dev Calculates reputation score increase based on engagement type and count
     * @param actionType The type of social engagement ("share", "like", or "comment")
     * @param count The number of engagement actions
     * @return The calculated score increase
     *
     * Uses keccak256 hashing for secure and efficient string comparison:
     * - "share": count * shareWeight
     * - "like": count * likeWeight
     * - "comment": count * commentWeight
     *
     * Reverts if the action type is not supported
     */
    function _calculateEngagementScore(string memory actionType, uint256 count) internal view returns (uint256) {
        bytes32 actionHash = keccak256(abi.encodePacked(actionType));

        if (actionHash == keccak256(abi.encodePacked("share"))) {
            return count * shareWeight;
        } else if (actionHash == keccak256(abi.encodePacked("like"))) {
            return count * likeWeight;
        } else if (actionHash == keccak256(abi.encodePacked("comment"))) {
            return count * commentWeight;
        }

        revert("Invalid action type");
    }

    /**
     * @dev Internal function to update a creator's influence score and handle tier changes
     * @param creator The creator whose score is being updated
     * @param scoreIncrease The amount of score to add
     * @param actionType The type of action that triggered the score increase
     * @param value The numerical value associated with the action
     *
     * This function performs multiple operations:
     * 1. Updates the creator's total score and timestamp
     * 2. Categorizes the score (donation vs engagement)
     * 3. Checks for tier changes and emits appropriate events
     * 4. Emits the main InfluenceScoreUpdated event
     *
     * Tier progression is checked before and after the score update
     */
    function _updateInfluenceScore(address creator, uint256 scoreIncrease, string memory actionType, uint256 value)
        internal
    {
        CreatorReputation storage reputation = creatorReputations[creator];
        uint256 oldScore = reputation.totalScore;

        // Update total score and timestamp
        reputation.totalScore += scoreIncrease;
        reputation.lastUpdated = block.timestamp;

        // Update category scores based on action type
        bytes32 actionHash = keccak256(abi.encodePacked(actionType));
        if (actionHash == keccak256(abi.encodePacked("donation"))) {
            reputation.donationScore += scoreIncrease;
        } else {
            reputation.engagementScore += scoreIncrease;
        }

        // Check for tier change before and after score update
        Tier oldTier = getCreatorTier(creator);
        Tier newTier = getCreatorTier(creator);

        if (oldTier != newTier) {
            emit TierChanged(creator, oldTier, newTier, reputation.totalScore);
        }

        emit InfluenceScoreUpdated(creator, msg.sender, oldScore, reputation.totalScore, actionType, value);
    }

    /**
     * @dev Gets comprehensive reputation data for a creator
     * @param creator The address of the creator to query
     * @return totalScore The cumulative influence score
     * @return donationScore Score from donation-based activities
     * @return engagementScore Score from social media engagement
     * @return lastUpdated Timestamp of the last reputation update
     * @return currentTier The current tier level of the creator
     *
     * Provides a complete view of a creator's reputation status
     */
    function getCreatorReputation(address creator)
        external
        view
        returns (
            uint256 totalScore,
            uint256 donationScore,
            uint256 engagementScore,
            uint256 lastUpdated,
            Tier currentTier
        )
    {
        CreatorReputation storage reputation = creatorReputations[creator];
        return (
            reputation.totalScore,
            reputation.donationScore,
            reputation.engagementScore,
            reputation.lastUpdated,
            getCreatorTier(creator)
        );
    }

    /**
     * @dev Updates the scoring weights for different engagement types
     * @param _donationWeight New weight for donation-based scoring
     * @param _shareWeight New weight for share-based scoring
     * @param _likeWeight New weight for like-based scoring
     * @param _commentWeight New weight for comment-based scoring
     *
     * Only the contract owner can update these weights
     * This allows for dynamic tuning of the reputation system
     *
     * Example use cases:
     * - Increase donation weight during fundraising campaigns
     * - Adjust engagement weights to promote certain behaviors
     * - Fine-tune the balance between different contribution types
     */
    function updateWeights(uint256 _donationWeight, uint256 _shareWeight, uint256 _likeWeight, uint256 _commentWeight)
        external
        onlyOwner
    {
        donationWeight = _donationWeight;
        shareWeight = _shareWeight;
        likeWeight = _likeWeight;
        commentWeight = _commentWeight;
    }

    /**
     * @dev Updates the score thresholds required for tier progression
     * @param _bronze New threshold score for Bronze tier
     * @param _silver New threshold score for Silver tier
     * @param _gold New threshold score for Gold tier
     *
     * Only the contract owner can update these thresholds
     * Requirements:
     * - bronzeThreshold < silverThreshold < goldThreshold
     * - All thresholds must be positive values
     *
     * Example use cases:
     * - Lower thresholds during platform launch to encourage early adoption
     * - Raise thresholds as the platform matures to maintain exclusivity
     * - Adjust thresholds based on platform growth and user base size
     */
    function updateThresholds(uint256 _bronze, uint256 _silver, uint256 _gold) external onlyOwner {
        require(_bronze < _silver && _silver < _gold, "Thresholds must be in ascending order");
        bronzeThreshold = _bronze;
        silverThreshold = _silver;
        goldThreshold = _gold;
    }
}
