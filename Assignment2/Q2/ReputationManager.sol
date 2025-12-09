// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/access/Ownable.sol";

interface IInfluencerNFT {
    function updateInfluence(
        address creator,
        uint256 newScore,
        string calldata newTier
    ) external;

    function creatorTokenId(address creator) external view returns (uint256);
}

/// @title Influence Reputation Manager
/// @notice Responsible for maintaining influence scores, computing tiers,
///         validating authorized updaters (oracles), and synchronizing
///         reputation changes back into the InfluencerNFT contract.
///         This contract acts as the single source of truth for creators'
///         influence metrics.
contract ReputationManager is Ownable(msg.sender) {
    IInfluencerNFT public influencerNFT;

    // ------------------------------------------------------------------------
    // Tier Thresholds
    // ------------------------------------------------------------------------
    // These values define the cutoff points for Bronze/Silver/Gold tiers.
    // They can be adjusted by modifying these constants if the platform decides
    // to rebalance the reputation system.
    uint256 public constant SILVER_THRESHOLD = 100;
    uint256 public constant GOLD_THRESHOLD   = 500;

    // ------------------------------------------------------------------------
    // Reputation Data Structure
    // ------------------------------------------------------------------------
    struct Reputation {
        uint256 score;   // Current influence score
        string tier;     // Current tier label
        bool exists;     // Whether the creator’s reputation entry has been initialized
    }

    // Mapping from creator address → reputation struct
    mapping(address => Reputation) public reputations;

    // ------------------------------------------------------------------------
    // Oracle System
    // ------------------------------------------------------------------------
    /// @notice Oracles are trusted addresses (including other contracts)
    ///         that are permitted to update influence scores.  
    mapping(address => bool) public isOracle;

    event OracleUpdated(address indexed oracle, bool allowed);

    /// @notice Emitted whenever a reputation score or tier changes.
    event InfluenceUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string newTier
    );

    // ------------------------------------------------------------------------
    // Constructor
    // ------------------------------------------------------------------------
    /// @param nftAddress Address of the deployed InfluencerNFT contract.
    ///        All score/tier updates are forwarded to the NFT contract.
    constructor(address nftAddress) {
        require(nftAddress != address(0), "Invalid NFT address");
        influencerNFT = IInfluencerNFT(nftAddress);
    }

    // ------------------------------------------------------------------------
    // Oracle Management
    // ------------------------------------------------------------------------

    /// @notice Grant or revoke oracle permission for an address.
    /// @dev Only the contract owner can change oracle permissions.
    function setOracle(address oracle, bool allowed) external onlyOwner {
        isOracle[oracle] = allowed;
        emit OracleUpdated(oracle, allowed);
    }

    /// @dev Modifier allowing only owner or approved oracle addresses
    ///      to update reputation scores.
    modifier onlyOracleOrOwner() {
        require(
            msg.sender == owner() || isOracle[msg.sender],
            "Not authorized"
        );
        _;
    }

    // ------------------------------------------------------------------------
    // Score Update Logic
    // ------------------------------------------------------------------------


    function initializeReputationRecord(address creator) external {
        require(msg.sender == address(influencerNFT), "Only InfluencerNFT can call this function");
        
        // Initialize the creator's reputation entry with default value
        Reputation storage rep = reputations[creator];
        require(!rep.exists, "Creator reputation already exists");

        rep.exists = true;
        rep.score = 0;
        rep.tier = "bronze";
    }
    /// @notice Increase a creator's influence score.
    /// @dev Used for positive engagement actions such as likes, follows,
    ///      reposts, tips, or other platform interactions.
    /// @param creator Creator address (must already have an NFT profile)
    /// @param points Number of points to add
    function addScore(address creator, uint256 points)
        external
        onlyOracleOrOwner
    {
        _updateScoreInternal(creator, points, true);
    }

    /// @notice Decrease a creator's influence score.
    /// @dev Used for penalties, negative behavior, or platform moderation.
    function subtractScore(address creator, uint256 points)
        external
        onlyOracleOrOwner
    {
        _updateScoreInternal(creator, points, false);
    }

    /// @notice Oracle entry point specifically intended for FanToken boosts,
    ///         but functionally equivalent to addScore.
    function boostFromToken(address creator, uint256 points)
        external
        onlyOracleOrOwner
    {
        _updateScoreInternal(creator, points, true);
    }

    // Core internal function for all score updates.
    function _updateScoreInternal(
        address creator,
        uint256 points,
        bool increase
    ) internal {
        // Ensure creator is registered with the NFT contract
        require(
            influencerNFT.creatorTokenId(creator) != 0,
            "Creator not registered in NFT"
        );

        Reputation storage rep = reputations[creator];

        // Initialize reputation entry if first update
        if (!rep.exists) {
            rep.exists = true;
            rep.tier = "Bronze";
        }

        uint256 oldScore = rep.score;
        uint256 newScore;

        // Apply score change
        if (increase) {
            newScore = oldScore + points;
        } else {
            // Prevent negative score values
            newScore = (points >= oldScore) ? 0 : oldScore - points;
        }

        rep.score = newScore;

        // Compute the new tier for this updated score
        string memory newTier = _calculateTier(newScore);

        // Update tier only if it has actually changed
        if (
            keccak256(bytes(rep.tier)) != keccak256(bytes(newTier))
        ) {
            rep.tier = newTier;
        }

        // Synchronize data to NFT contract
        influencerNFT.updateInfluence(creator, newScore, rep.tier);

        emit InfluenceUpdated(creator, oldScore, newScore, rep.tier);
    }

    // ------------------------------------------------------------------------
    // Tier Calculation
    // ------------------------------------------------------------------------

    /// @notice Compute tier based solely on score thresholds.
    /// @param score The updated score
    /// @return tier A string representing the creator's tier
    function _calculateTier(uint256 score)
        internal
        pure
        returns (string memory)
    {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    // ------------------------------------------------------------------------
    // Read-Only Helper
    // ------------------------------------------------------------------------

    /// @notice Retrieve a creator's current score and tier.
    function getReputation(address creator)
        external
        view
        returns (uint256 score, string memory tier)
    {
        Reputation storage rep = reputations[creator];
        return (rep.score, rep.tier);
    }
}
