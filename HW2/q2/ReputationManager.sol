// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";
import "./FanToken.sol";

/**
 * @title ReputationManager
 * @dev Manages creator influence scores and tier system
 */
contract ReputationManager is Ownable {
    // Influencer NFT contract
    InfluencerNFT public influencerNFT;
    
    // Fan token contract (optional)
    FanToken public fanToken;

    // Event definitions
    event InfluenceUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string tier,
        string actionType
    );

    event ScoreBoosted(
        address indexed fan,
        address indexed creator,
        uint256 amount,
        uint256 pointsAdded
    );

    // Action types and corresponding points
    struct ActionPoints {
        uint256 like;
        uint256 share;
        uint256 donation;
        uint256 purchase;
    }

    ActionPoints public actionPoints;
    
    // Administrator/Oracle addresses
    mapping(address => bool) public oracles;

    modifier onlyOracle() {
        require(oracles[msg.sender] || msg.sender == owner(), "Not authorized oracle");
        _;
    }

    constructor(address _influencerNFT) {
        influencerNFT = InfluencerNFT(_influencerNFT);
        
        // Set points for various actions
        actionPoints = ActionPoints({
            like: 1,
            share: 3,
            donation: 5,
            purchase: 10
        });
        
        oracles[msg.sender] = true;
    }

    /**
     * @dev Set the fan token contract address
     */
    function setFanToken(address _fanToken) external onlyOwner {
        fanToken = FanToken(_fanToken);
    }

    /**
     * @dev Add/remove Oracle address
     */
    function setOracle(address oracle, bool status) external onlyOwner {
        oracles[oracle] = status;
    }

    /**
     * @dev Update action points configuration
     */
    function setActionPoints(
        uint256 like,
        uint256 share,
        uint256 donation,
        uint256 purchase
    ) external onlyOwner {
        actionPoints = ActionPoints({
            like: like,
            share: share,
            donation: donation,
            purchase: purchase
        });
    }

    /**
     * @dev Update creator score (only callable by Oracle)
     */
    function updateScore(
        address creator,
        uint256 points,
        string memory actionType
    ) external onlyOracle {
        uint256 currentTokenId = influencerNFT.creatorTokenId(creator);
        require(currentTokenId != 0, "Creator not registered");

        (, , uint256 currentScore, string memory currentTier, ) = influencerNFT.creatorInfo(currentTokenId);
        uint256 newScore = currentScore + points;

        string memory newTier = influencerNFT.updateInfluenceScore(creator, newScore);

        emit InfluenceUpdated(creator, currentScore, newScore, newTier, actionType);
    }

    /**
     * @dev Record like action
     */
    function recordLike(address creator) external onlyOracle {
        updateScore(creator, actionPoints.like, "like");
    }

    /**
     * @dev Record share action
     */
    function recordShare(address creator) external onlyOracle {
        updateScore(creator, actionPoints.share, "share");
    }

    /**
     * @dev Record donation action
     */
    function recordDonation(address creator, uint256 amount) external onlyOracle {
        uint256 points = actionPoints.donation * (amount / 1e16); // 5 points per 0.01 ETH
        updateScore(creator, points, "donation");
    }

    /**
     * @dev Boost influence using fan tokens
     */
    function boostInfluence(address creator, uint256 amount) external {
        require(address(fanToken) != address(0), "FanToken not set");
        require(creator != msg.sender, "Cannot boost yourself");
        
        // Transfer fan tokens
        fanToken.transferFrom(msg.sender, address(this), amount);
        
        // Calculate influence points to add (1 token = 1 point)
        uint256 tokenId = influencerNFT.creatorTokenId(creator);
        require(tokenId != 0, "Creator not registered");

        (, , uint256 currentScore, , ) = influencerNFT.creatorInfo(tokenId);
        uint256 newScore = currentScore + amount;

        string memory newTier = influencerNFT.updateInfluenceScore(creator, newScore);

        emit ScoreBoosted(msg.sender, creator, amount, amount);
        emit InfluenceUpdated(creator, currentScore, newScore, newTier, "boost");
    }

    /**
     * @dev Get current action points configuration
     */
    function getActionPoints() external view returns (ActionPoints memory) {
        return actionPoints;
    }
}