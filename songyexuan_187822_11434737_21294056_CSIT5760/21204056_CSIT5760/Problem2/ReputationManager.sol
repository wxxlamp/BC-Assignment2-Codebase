// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.3/contracts/access/Ownable.sol";

// Interface for InfluencerNFT
interface InfluencerNFT {
    function getCreatorInfo(address creator) external view returns (
        string memory creatorName,
        string memory category,
        string memory avatarURI,
        uint256 influenceScore,
        string memory currentTier,
        uint256 tokenId
    );
    function updateCreatorScore(address creator, uint256 newScore, string memory newTier) external;
}

/**
 * @title ReputationManager
 * @dev Manages creator influence scores and tier system with simplified deployment
 */
contract ReputationManager is Ownable {
    
    // Influencer NFT contract interface
    InfluencerNFT public influencerNFT;
    
    // Events
    event InfluenceUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string oldTier,
        string newTier,
        uint256 pointsAdded,
        string actionType
    );
    event DonationReceived(
        address indexed creator,
        address indexed donor,
        uint256 amount,
        uint256 pointsEarned
    );
    
    // Points configuration
    uint256 public constant LIKE_POINTS = 1;
    uint256 public constant SHARE_POINTS = 5;
    uint256 public constant DONATION_POINTS_PER_ETH = 100; // 100 points per 0.01 ETH donation
    
    // Authorized updaters (could be external systems or oracles)
    mapping(address => bool) public authorizedUpdaters;
    
    /**
     * @dev Constructor - No parameters needed for simplified deployment
     */
    constructor() {
        authorizedUpdaters[msg.sender] = true; // Contract deployer auto-authorized
    }
    
    /**
     * @dev Set the Influencer NFT contract address
     * @param _influencerNFT Address of the InfluencerNFT contract
     */
    function setInfluencerNFT(address _influencerNFT) external onlyOwner {
        influencerNFT = InfluencerNFT(_influencerNFT);
    }
    
    /**
     * @dev Authorize/revoke updaters
     * @param updater Updater address
     * @param isAuthorized Whether authorized
     */
    function setAuthorizedUpdater(address updater, bool isAuthorized) external onlyOwner {
        authorizedUpdaters[updater] = isAuthorized;
    }
    
    /**
     * @dev Simulate like to increase influence
     * @param creator Creator address
     */
    function addLike(address creator) external {
        _updateScore(creator, LIKE_POINTS, "Like");
    }
    
    /**
     * @dev Simulate share to increase influence
     * @param creator Creator address
     */
    function addShare(address creator) external {
        _updateScore(creator, SHARE_POINTS, "Share");
    }
    
    /**
     * @dev Donate to increase creator influence
     * @param creator Creator address
     */
    function donateToCreator(address creator) external payable {
        require(msg.value > 0, "Donation must be greater than 0");
        
        uint256 pointsEarned = (msg.value * DONATION_POINTS_PER_ETH) / 0.01 ether;
        
        // Transfer donated ETH to creator
        payable(creator).transfer(msg.value);
        
        _updateScore(creator, pointsEarned, "Donation");
        
        emit DonationReceived(creator, msg.sender, msg.value, pointsEarned);
    }
    
    /**
     * @dev Update creator score (only callable by authorized addresses)
     * @param creator Creator address
     * @param points Points to add
     */
    function updateScore(address creator, uint256 points) external {
        require(authorizedUpdaters[msg.sender], "Not authorized to update score");
        _updateScore(creator, points, "System");
    }
    
    /**
     * @dev Internal score update logic
     * @param creator Creator address
     * @param points Points to add
     * @param actionType Action type
     */
    function _updateScore(address creator, uint256 points, string memory actionType) internal {
        require(address(influencerNFT) != address(0), "InfluencerNFT not set");
        
        // Get current information
        (, , , uint256 currentScore, string memory currentTier, ) = influencerNFT.getCreatorInfo(creator);
        
        uint256 newScore = currentScore + points;
        string memory newTier = _computeTier(newScore);
        
        // Update score and tier in NFT contract
        influencerNFT.updateCreatorScore(creator, newScore, newTier);
        
        emit InfluenceUpdated(
            creator,
            currentScore,
            newScore,
            currentTier,
            newTier,
            points,
            actionType
        );
    }
    
    /**
     * @dev Compute tier based on score
     * @param score Influence score
     */
    function _computeTier(uint256 score) internal pure returns (string memory) {
        if (score >= 1000) {
            return "Gold";
        } else if (score >= 500) {
            return "Silver";
        } else if (score >= 100) {
            return "Bronze";
        } else {
            return "Newbie";
        }
    }
    
    /**
     * @dev Get tier information
     * @param score Score
     */
    function getTierInfo(uint256 score) external pure returns (string memory tier, uint256 nextTierThreshold) {
        tier = _computeTier(score);
        
        if (keccak256(bytes(tier)) == keccak256(bytes("Newbie"))) {
            nextTierThreshold = 100;
        } else if (keccak256(bytes(tier)) == keccak256(bytes("Bronze"))) {
            nextTierThreshold = 500;
        } else if (keccak256(bytes(tier)) == keccak256(bytes("Silver"))) {
            nextTierThreshold = 1000;
        } else {
            nextTierThreshold = 0; // Gold is highest tier
        }
    }
    
    /**
     * @dev Check if InfluencerNFT is set
     */
    function isInfluencerNFTSet() external view returns (bool) {
        return address(influencerNFT) != address(0);
    }
    
    /**
     * @dev Withdraw contract ETH (owner only)
     */
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        payable(owner()).transfer(balance);
    }
}