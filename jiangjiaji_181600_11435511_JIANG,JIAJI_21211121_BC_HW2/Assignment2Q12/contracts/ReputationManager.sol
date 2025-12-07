// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";
import "./FanToken.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ReputationManager
 * @dev Manages influence score updates and tier promotions for creators.
 *      Integrates with FanToken to allow fans to boost creator influence.
 */
contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;
    FanToken public fanToken;

    // Points awarded for different actions
    uint256 public constant POINTS_PER_LIKE = 1;
    uint256 public constant POINTS_PER_SHARE = 5;
    uint256 public constant POINTS_PER_DONATION = 10;
    uint256 public constant POINTS_PER_FAN_BOOST = 50;

    // Mapping to track authorized oracles (addresses that can record actions)
    mapping(address => bool) public authorizedOracles;

    event ActionRecorded(address indexed creator, string actionType, uint256 points);
    event FanBoosted(address indexed fan, address indexed creator, uint256 tokensBurned, uint256 pointsGained);
    event OracleAuthorized(address indexed oracle);
    event OracleRevoked(address indexed oracle);

    modifier onlyOracle() {
        require(authorizedOracles[msg.sender] || msg.sender == owner(), "Not authorized oracle");
        _;
    }

    constructor(address _influencerNFT, address _fanToken) {
        require(_influencerNFT != address(0), "Invalid NFT address");
        require(_fanToken != address(0), "Invalid token address");
        influencerNFT = InfluencerNFT(_influencerNFT);
        fanToken = FanToken(_fanToken);
    }

    /**
     * @dev Authorize an oracle address to record actions
     * @param oracle Address to authorize
     */
    function authorizeOracle(address oracle) external onlyOwner {
        require(oracle != address(0), "Invalid oracle address");
        authorizedOracles[oracle] = true;
        emit OracleAuthorized(oracle);
    }

    /**
     * @dev Revoke oracle authorization
     * @param oracle Address to revoke
     */
    function revokeOracle(address oracle) external onlyOwner {
        authorizedOracles[oracle] = false;
        emit OracleRevoked(oracle);
    }

    /**
     * @dev Record a like action for a creator
     * @param creator Creator's address
     */
    function recordLike(address creator) external onlyOracle {
        _addPoints(creator, POINTS_PER_LIKE, "like");
    }

    /**
     * @dev Record a share action for a creator
     * @param creator Creator's address
     */
    function recordShare(address creator) external onlyOracle {
        _addPoints(creator, POINTS_PER_SHARE, "share");
    }

    /**
     * @dev Record a donation action for a creator
     * @param creator Creator's address
     */
    function recordDonation(address creator) external onlyOracle {
        _addPoints(creator, POINTS_PER_DONATION, "donation");
    }

    /**
     * @dev Fan boosts creator's influence by burning FAN tokens
     * @param creator Creator to boost
     * @param tokenAmount Amount of FAN tokens to burn
     */
    function boostWithTokens(address creator, uint256 tokenAmount) external {
        require(influencerNFT.hasMinted(creator), "Creator not registered");
        require(tokenAmount >= fanToken.TOKENS_PER_BOOST(), "Insufficient tokens for boost");
        
        // Burn tokens from the fan
        fanToken.burnForBoost(msg.sender, tokenAmount, creator);
        
        // Award points to creator
        _addPoints(creator, POINTS_PER_FAN_BOOST, "fan_boost");
        
        emit FanBoosted(msg.sender, creator, tokenAmount, POINTS_PER_FAN_BOOST);
    }

    /**
     * @dev Internal function to add points and update NFT contract
     * @param creator Creator's address
     * @param points Points to add
     * @param actionType Type of action performed
     */
    function _addPoints(address creator, uint256 points, string memory actionType) internal {
        require(influencerNFT.hasMinted(creator), "Creator not registered");
        
        influencerNFT.updateInfluenceScore(creator, points);
        emit ActionRecorded(creator, actionType, points);
    }

    /**
     * @dev Batch record multiple actions (gas optimization)
     * @param creators Array of creator addresses
     * @param actionTypes Array of action types (0=like, 1=share, 2=donation)
     */
    function batchRecordActions(address[] calldata creators, uint8[] calldata actionTypes) external onlyOracle {
        require(creators.length == actionTypes.length, "Array length mismatch");
        
        for (uint256 i = 0; i < creators.length; i++) {
            uint256 points;
            string memory actionName;
            
            if (actionTypes[i] == 0) {
                points = POINTS_PER_LIKE;
                actionName = "like";
            } else if (actionTypes[i] == 1) {
                points = POINTS_PER_SHARE;
                actionName = "share";
            } else if (actionTypes[i] == 2) {
                points = POINTS_PER_DONATION;
                actionName = "donation";
            } else {
                revert("Invalid action type");
            }
            
            _addPoints(creators[i], points, actionName);
        }
    }

    /**
     * @dev Get creator's current influence score and tier
     * @param creator Creator's address
     * @return score Current influence score
     * @return tier Current tier string
     */
    function getCreatorStats(address creator) external view returns (uint256 score, string memory tier) {
        InfluencerNFT.CreatorProfile memory profile = influencerNFT.getCreatorProfile(creator);
        return (profile.influenceScore, profile.tier);
    }
}
