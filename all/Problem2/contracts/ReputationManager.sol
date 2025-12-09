// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";

/**
 * @title ReputationManager
 * @dev Manages influence score updates and tier promotions for creators
 */
contract ReputationManager {
    InfluencerNFT public influencerNFT;
    
    // Interaction types and their point values
    uint256 public constant LIKE_POINTS = 1;
    uint256 public constant SHARE_POINTS = 5;
    uint256 public constant DONATION_POINTS_PER_ETH = 100;
    uint256 public constant SALE_POINTS = 50;
    
    // Tracking
    mapping(address => uint256) public totalInteractions;
    mapping(address => uint256) public totalDonationsReceived;
    
    // Events
    event InteractionRecorded(address indexed creator, string interactionType, uint256 points);
    event DonationReceived(address indexed donor, address indexed creator, uint256 amount, uint256 points);
    
    constructor(address _influencerNFT) {
        require(_influencerNFT != address(0), "Invalid NFT contract address");
        influencerNFT = InfluencerNFT(_influencerNFT);
    }
    
    /**
     * @dev Record a like interaction
     * @param creator Creator's address
     */
    function recordLike(address creator) external {
        require(influencerNFT.isCreator(creator), "Not a registered creator");
        
        influencerNFT.updateInfluenceScore(creator, LIKE_POINTS);
        totalInteractions[creator]++;
        
        emit InteractionRecorded(creator, "Like", LIKE_POINTS);
    }
    
    /**
     * @dev Record a share interaction
     * @param creator Creator's address
     */
    function recordShare(address creator) external {
        require(influencerNFT.isCreator(creator), "Not a registered creator");
        
        influencerNFT.updateInfluenceScore(creator, SHARE_POINTS);
        totalInteractions[creator]++;
        
        emit InteractionRecorded(creator, "Share", SHARE_POINTS);
    }
    
    /**
     * @dev Record a sale
     * @param creator Creator's address
     */
    function recordSale(address creator) external {
        require(influencerNFT.isCreator(creator), "Not a registered creator");
        
        influencerNFT.updateInfluenceScore(creator, SALE_POINTS);
        totalInteractions[creator]++;
        
        emit InteractionRecorded(creator, "Sale", SALE_POINTS);
    }
    
    /**
     * @dev Donate to a creator (boosts their influence)
     * @param creator Creator's address
     */
    function donateToCreator(address creator) external payable {
        require(influencerNFT.isCreator(creator), "Not a registered creator");
        require(msg.value > 0, "Donation must be greater than zero");
        
        // Calculate points based on donation amount
        uint256 points = (msg.value * DONATION_POINTS_PER_ETH) / 1 ether;
        
        influencerNFT.updateInfluenceScore(creator, points);
        totalDonationsReceived[creator] += msg.value;
        totalInteractions[creator]++;
        
        // Transfer donation to creator
        (bool success, ) = payable(creator).call{value: msg.value}("");
        require(success, "Donation transfer failed");
        
        emit DonationReceived(msg.sender, creator, msg.value, points);
        emit InteractionRecorded(creator, "Donation", points);
    }
    
    /**
     * @dev Batch record multiple interactions
     * @param creator Creator's address
     * @param likes Number of likes
     * @param shares Number of shares
     * @param sales Number of sales
     */
    function batchRecordInteractions(
        address creator,
        uint256 likes,
        uint256 shares,
        uint256 sales
    ) external {
        require(influencerNFT.isCreator(creator), "Not a registered creator");
        
        uint256 totalPoints = (likes * LIKE_POINTS) + (shares * SHARE_POINTS) + (sales * SALE_POINTS);
        
        if (totalPoints > 0) {
            influencerNFT.updateInfluenceScore(creator, totalPoints);
            totalInteractions[creator] += (likes + shares + sales);
            
            emit InteractionRecorded(creator, "Batch", totalPoints);
        }
    }
    
    /**
     * @dev Get creator statistics
     * @param creator Creator's address
     */
    function getCreatorStats(address creator) external view returns (
        uint256 interactions,
        uint256 donations,
        uint256 influenceScore,
        string memory tier
    ) {
        require(influencerNFT.isCreator(creator), "Not a registered creator");
        
        (, , uint256 score, string memory currentTier, ) = influencerNFT.getCreatorProfile(creator);
        
        return (
            totalInteractions[creator],
            totalDonationsReceived[creator],
            score,
            currentTier
        );
    }
}
