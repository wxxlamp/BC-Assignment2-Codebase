// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./InfluencerNFT.sol";
import "./FanToken.sol";

/**
 * @title ReputationManager
 * @author Du Jun Rong
 * @dev Manages influence score updates, tier promotions, and fan engagement mechanics.
 * This contract acts as the central hub for all reputation-related operations.
 */
contract ReputationManager is Ownable, ReentrancyGuard {
    
    /// @dev Reference to the InfluencerNFT contract
    InfluencerNFT public influencerNFT;
    
    /// @dev Reference to the FanToken contract
    FanToken public fanToken;
    
    /// @dev Points awarded per interaction type
    uint256 public constant POINTS_PER_LIKE = 1;
    uint256 public constant POINTS_PER_SHARE = 5;
    uint256 public constant POINTS_PER_COMMENT = 3;
    uint256 public constant POINTS_PER_DONATION_WEI = 10; // 10 points per wei donated
    uint256 public constant POINTS_PER_FAN_TOKEN = 2; // 2 points per FAN token spent
    
    /// @dev Minimum donation amount in wei
    uint256 public constant MIN_DONATION = 0.001 ether;
    
    /// @dev Mapping to track interaction counts per creator
    mapping(address => uint256) public totalLikes;
    mapping(address => uint256) public totalShares;
    mapping(address => uint256) public totalComments;
    mapping(address => uint256) public totalDonations;
    
    /// @dev Mapping to prevent spam (cooldown per user per creator)
    mapping(address => mapping(address => uint256)) public lastInteractionTime;
    uint256 public constant INTERACTION_COOLDOWN = 1 minutes;
    
    /// @notice Event emitted when a fan likes a creator's content
    event ContentLiked(address indexed fan, address indexed creator, uint256 pointsAwarded);
    
    /// @notice Event emitted when a fan shares a creator's content
    event ContentShared(address indexed fan, address indexed creator, uint256 pointsAwarded);
    
    /// @notice Event emitted when a fan comments on a creator's content
    event ContentCommented(address indexed fan, address indexed creator, uint256 pointsAwarded);
    
    /// @notice Event emitted when a fan donates to a creator
    event DonationReceived(address indexed fan, address indexed creator, uint256 amount, uint256 pointsAwarded);
    
    /// @notice Event emitted when fan tokens are used to boost influence
    event InfluenceBoosted(address indexed fan, address indexed creator, uint256 tokensSpent, uint256 pointsAwarded);
    
    /**
     * @dev Constructor
     * @param _influencerNFT Address of the InfluencerNFT contract
     * @param _fanToken Address of the FanToken contract
     */
    constructor(address _influencerNFT, address _fanToken) Ownable(msg.sender) {
        require(_influencerNFT != address(0), "ReputationManager: invalid NFT address");
        require(_fanToken != address(0), "ReputationManager: invalid token address");
        
        influencerNFT = InfluencerNFT(_influencerNFT);
        fanToken = FanToken(_fanToken);
    }
    
    /**
     * @notice Record a "like" interaction for a creator
     * @param creator The creator receiving the like
     */
    function likeContent(address creator) external {
        _checkInteractionCooldown(msg.sender, creator);
        _verifyCreatorExists(creator);
        
        totalLikes[creator]++;
        lastInteractionTime[msg.sender][creator] = block.timestamp;
        
        influencerNFT.updateInfluenceScore(creator, POINTS_PER_LIKE);
        emit ContentLiked(msg.sender, creator, POINTS_PER_LIKE);
    }
    
    /**
     * @notice Record a "share" interaction for a creator
     * @param creator The creator whose content is being shared
     */
    function shareContent(address creator) external {
        _checkInteractionCooldown(msg.sender, creator);
        _verifyCreatorExists(creator);
        
        totalShares[creator]++;
        lastInteractionTime[msg.sender][creator] = block.timestamp;
        
        influencerNFT.updateInfluenceScore(creator, POINTS_PER_SHARE);
        emit ContentShared(msg.sender, creator, POINTS_PER_SHARE);
    }
    
    /**
     * @notice Record a "comment" interaction for a creator
     * @param creator The creator receiving the comment
     */
    function commentOnContent(address creator) external {
        _checkInteractionCooldown(msg.sender, creator);
        _verifyCreatorExists(creator);
        
        totalComments[creator]++;
        lastInteractionTime[msg.sender][creator] = block.timestamp;
        
        influencerNFT.updateInfluenceScore(creator, POINTS_PER_COMMENT);
        emit ContentCommented(msg.sender, creator, POINTS_PER_COMMENT);
    }
    
    /**
     * @notice Donate ETH to a creator to boost their influence
     * @param creator The creator receiving the donation
     */
    function donateToCreator(address creator) external payable nonReentrant {
        require(msg.value >= MIN_DONATION, "ReputationManager: donation too small");
        _verifyCreatorExists(creator);
        
        totalDonations[creator] += msg.value;
        
        // Calculate points based on donation amount
        uint256 points = (msg.value / 1 wei) * POINTS_PER_DONATION_WEI;
        
        // Transfer donation to creator
        (bool success, ) = payable(creator).call{value: msg.value}("");
        require(success, "ReputationManager: donation transfer failed");
        
        influencerNFT.updateInfluenceScore(creator, points);
        emit DonationReceived(msg.sender, creator, msg.value, points);
    }
    
    /**
     * @notice Spend FAN tokens to boost a creator's influence
     * @param creator The creator to boost
     * @param tokenAmount Amount of FAN tokens to spend
     */
    function boostWithTokens(address creator, uint256 tokenAmount) external nonReentrant {
        require(tokenAmount > 0, "ReputationManager: amount must be positive");
        _verifyCreatorExists(creator);
        
        // Spend tokens (this will burn them)
        fanToken.spendForBoost(msg.sender, creator, tokenAmount);
        
        // Award influence points
        uint256 points = tokenAmount * POINTS_PER_FAN_TOKEN;
        influencerNFT.updateInfluenceScore(creator, points);
        
        emit InfluenceBoosted(msg.sender, creator, tokenAmount, points);
    }
    
    /**
     * @notice Batch update scores for multiple creators (admin function for off-chain data sync)
     * @param creators Array of creator addresses
     * @param pointsArray Array of points to award to each creator
     */
    function batchUpdateScores(address[] calldata creators, uint256[] calldata pointsArray) external onlyOwner {
        require(creators.length == pointsArray.length, "ReputationManager: array length mismatch");
        
        for (uint256 i = 0; i < creators.length; i++) {
            if (pointsArray[i] > 0) {
                influencerNFT.updateInfluenceScore(creators[i], pointsArray[i]);
            }
        }
    }
    
    /**
     * @notice Get comprehensive statistics for a creator
     * @param creator The creator's address
     * @return likes Total likes received
     * @return shares Total shares received
     * @return comments Total comments received
     * @return donations Total donation amount in wei
     */
    function getCreatorStats(address creator) external view returns (
        uint256 likes,
        uint256 shares,
        uint256 comments,
        uint256 donations
    ) {
        return (
            totalLikes[creator],
            totalShares[creator],
            totalComments[creator],
            totalDonations[creator]
        );
    }
    
    /**
     * @dev Check if interaction cooldown has passed
     */
    function _checkInteractionCooldown(address fan, address creator) private view {
        uint256 lastTime = lastInteractionTime[fan][creator];
        require(
            block.timestamp >= lastTime + INTERACTION_COOLDOWN,
            "ReputationManager: interaction cooldown active"
        );
    }
    
    /**
     * @dev Verify that a creator is registered
     */
    function _verifyCreatorExists(address creator) private view {
        (string memory name, , , , ) = influencerNFT.getCreatorProfile(creator);
        require(bytes(name).length > 0, "ReputationManager: creator not registered");
    }
    
    /**
     * @notice Emergency withdraw function (only owner)
     */
    function emergencyWithdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "ReputationManager: no balance to withdraw");
        
        (bool success, ) = payable(owner()).call{value: balance}("");
        require(success, "ReputationManager: withdrawal failed");
    }
    
    /**
     * @dev Receive function to accept ETH
     */
    receive() external payable {}
}
