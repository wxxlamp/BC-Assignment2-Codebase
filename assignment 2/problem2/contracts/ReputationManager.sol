// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";

/**
 * @title ReputationManager
 * @dev Manages influence score updates and tier promotions for creators
 * @notice Handles various interaction types that boost creator influence
 */
contract ReputationManager {
    // Reference to InfluencerNFT contract
    InfluencerNFT public influencerNFT;
    
    // Interaction types and their point values
    uint256 public constant LIKE_POINTS = 1;
    uint256 public constant SHARE_POINTS = 5;
    uint256 public constant COMMENT_POINTS = 3;
    uint256 public constant DONATION_MULTIPLIER = 10; // 10 points per 0.001 ETH
    
    // Minimum donation amount (0.001 ETH)
    uint256 public constant MIN_DONATION = 0.001 ether;
    
    // Interaction tracking
    struct InteractionLog {
        address fan;
        address creator;
        string interactionType;
        uint256 points;
        uint256 timestamp;
    }
    
    // Storage
    mapping(address => uint256) public totalInteractions;
    mapping(address => mapping(address => uint256)) public fanToCreatorInteractions;
    InteractionLog[] public interactionHistory;
    
    // Events
    event InteractionRecorded(
        address indexed fan,
        address indexed creator,
        string interactionType,
        uint256 points,
        uint256 timestamp
    );
    
    event DonationReceived(
        address indexed fan,
        address indexed creator,
        uint256 amount,
        uint256 points,
        uint256 timestamp
    );
    
    event ScoreUpdated(
        address indexed creator,
        uint256 newScore,
        string tier,
        uint256 timestamp
    );
    
    /**
     * @dev Constructor sets the InfluencerNFT contract address
     * @param _influencerNFT Address of the InfluencerNFT contract
     */
    constructor(address _influencerNFT) {
        require(_influencerNFT != address(0), "Invalid NFT contract address");
        influencerNFT = InfluencerNFT(_influencerNFT);
    }
    
    /**
     * @dev Record a like interaction
     * @param creator Address of the creator being liked
     */
    function recordLike(address creator) external {
        _recordInteraction(msg.sender, creator, "Like", LIKE_POINTS);
    }
    
    /**
     * @dev Record a share interaction
     * @param creator Address of the creator being shared
     */
    function recordShare(address creator) external {
        _recordInteraction(msg.sender, creator, "Share", SHARE_POINTS);
    }
    
    /**
     * @dev Record a comment interaction
     * @param creator Address of the creator being commented on
     */
    function recordComment(address creator) external {
        _recordInteraction(msg.sender, creator, "Comment", COMMENT_POINTS);
    }
    
    /**
     * @dev Make a donation to a creator
     * @param creator Address of the creator receiving donation
     */
    function donate(address creator) external payable {
        require(influencerNFT.isCreator(creator), "Creator not registered");
        require(msg.value >= MIN_DONATION, "Donation too small");
        
        // Calculate points based on donation amount
        uint256 points = (msg.value / MIN_DONATION) * DONATION_MULTIPLIER;
        
        // Transfer funds to creator
        (bool success, ) = payable(creator).call{value: msg.value}("");
        require(success, "Donation transfer failed");
        
        // Update influence score
        influencerNFT.updateInfluence(creator, points);
        
        // Record interaction
        totalInteractions[creator]++;
        fanToCreatorInteractions[msg.sender][creator]++;
        
        interactionHistory.push(InteractionLog({
            fan: msg.sender,
            creator: creator,
            interactionType: "Donation",
            points: points,
            timestamp: block.timestamp
        }));
        
        emit DonationReceived(
            msg.sender,
            creator,
            msg.value,
            points,
            block.timestamp
        );
        
        emit InteractionRecorded(
            msg.sender,
            creator,
            "Donation",
            points,
            block.timestamp
        );
    }
    
    /**
     * @dev Internal function to record interactions
     * @param fan Address of the fan interacting
     * @param creator Address of the creator
     * @param interactionType Type of interaction
     * @param points Points to award
     */
    function _recordInteraction(
        address fan,
        address creator,
        string memory interactionType,
        uint256 points
    ) internal {
        require(influencerNFT.isCreator(creator), "Creator not registered");
        require(fan != creator, "Cannot interact with yourself");
        
        // Update influence score
        influencerNFT.updateInfluence(creator, points);
        
        // Record interaction
        totalInteractions[creator]++;
        fanToCreatorInteractions[fan][creator]++;
        
        interactionHistory.push(InteractionLog({
            fan: fan,
            creator: creator,
            interactionType: interactionType,
            points: points,
            timestamp: block.timestamp
        }));
        
        emit InteractionRecorded(
            fan,
            creator,
            interactionType,
            points,
            block.timestamp
        );
    }
    
    /**
     * @dev Batch update scores for multiple creators (admin function)
     * @param creators Array of creator addresses
     * @param points Array of points to award
     */
    function batchUpdateScores(
        address[] calldata creators,
        uint256[] calldata points
    ) external {
        require(creators.length == points.length, "Array length mismatch");
        require(creators.length > 0, "Empty arrays");
        
        for (uint256 i = 0; i < creators.length; i++) {
            if (influencerNFT.isCreator(creators[i]) && points[i] > 0) {
                influencerNFT.updateInfluence(creators[i], points[i]);
            }
        }
    }
    
    /**
     * @dev Get total interactions for a creator
     * @param creator Address of the creator
     * @return Total number of interactions
     */
    function getCreatorInteractions(address creator) external view returns (uint256) {
        return totalInteractions[creator];
    }
    
    /**
     * @dev Get interactions between a fan and creator
     * @param fan Address of the fan
     * @param creator Address of the creator
     * @return Number of interactions
     */
    function getFanCreatorInteractions(
        address fan,
        address creator
    ) external view returns (uint256) {
        return fanToCreatorInteractions[fan][creator];
    }
    
    /**
     * @dev Get total number of recorded interactions
     * @return Total count
     */
    function getTotalInteractionCount() external view returns (uint256) {
        return interactionHistory.length;
    }
    
    /**
     * @dev Get interaction log by index
     * @param index Index in the interaction history
     * @return fan Fan address
     * @return creator Creator address
     * @return interactionType Type of interaction
     * @return points Points awarded
     * @return timestamp Timestamp of interaction
     */
    function getInteractionLog(uint256 index) external view returns (
        address fan,
        address creator,
        string memory interactionType,
        uint256 points,
        uint256 timestamp
    ) {
        require(index < interactionHistory.length, "Index out of bounds");
        
        InteractionLog memory log = interactionHistory[index];
        return (
            log.fan,
            log.creator,
            log.interactionType,
            log.points,
            log.timestamp
        );
    }
    
    /**
     * @dev Get recent interactions for a creator
     * @param creator Address of the creator
     * @param count Number of recent interactions to retrieve
     * @return Array of interaction logs
     */
    function getRecentInteractions(
        address creator,
        uint256 count
    ) external view returns (InteractionLog[] memory) {
        uint256 total = interactionHistory.length;
        uint256 resultCount = count > total ? total : count;
        
        InteractionLog[] memory results = new InteractionLog[](resultCount);
        uint256 resultIndex = 0;
        
        // Iterate backwards through history
        for (uint256 i = total; i > 0 && resultIndex < resultCount; i--) {
            if (interactionHistory[i - 1].creator == creator) {
                results[resultIndex] = interactionHistory[i - 1];
                resultIndex++;
            }
        }
        
        return results;
    }
}
