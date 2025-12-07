// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface IInfluencerNFT {
    function updateScore(address creator, uint256 points) external;
    function hasProfile(address creator) external view returns (bool);
}

/**
 * @title ReputationManager
 * @dev Manages creator reputation through social interactions and donations
 * 
 * CORE FEATURES (As per assignment):
 * -  Social interactions: Like (1pt), Comment (3pt), Share (5pt)
 * -  Fan donations: 1 ETH = 100 points
 * -  Anti-spam: One-time social interactions
 * -  Event logging: All influence changes recorded
 * -  Self-interaction prevention
 */
contract ReputationManager is Ownable, ReentrancyGuard {
    
    // ============================================
    // STATE VARIABLES
    // ============================================
    
    /// @dev Reference to InfluencerNFT contract
    IInfluencerNFT public immutable influencerNFT;
    
    // ============================================
    // CONSTANTS
    // ============================================
    
    /// @dev Point values for social interactions
    uint8 public constant LIKE_POINTS = 1;
    uint8 public constant COMMENT_POINTS = 3;
    uint8 public constant SHARE_POINTS = 5;
    
    /// @dev Donation conversion rate: 1 ETH = 100 points
    uint256 public constant POINTS_PER_ETH = 100;
    uint256 public constant MIN_DONATION = 0.001 ether;
    
    /// @dev Bit flags for interaction tracking
    uint8 private constant LIKED_FLAG = 1 << 0;      // 0x01
    uint8 private constant COMMENTED_FLAG = 1 << 1;  // 0x02
    uint8 private constant SHARED_FLAG = 1 << 2;     // 0x04
    
    // ============================================
    // STORAGE
    // ============================================
    
    /// @dev User => Creator => interaction flags (gas-optimized bit masking)
    mapping(address => mapping(address => uint8)) private userInteractions;
    
    // ============================================
    // EVENTS
    // ============================================
    
    /**
     * @dev Emitted when influence score increases
     * @notice Required by assignment: "Emit events each time influence increases"
     */
    event InfluenceUpdated(
        address indexed creator,
        address indexed user,
        string interactionType,  // "like", "comment", "share", "donation"
        uint256 pointsAwarded,
        uint256 timestamp
    );
    
    // ============================================
    // ERRORS
    // ============================================
    
    error ProfileNotFound();
    error SelfInteraction();
    error AlreadyInteracted();
    error InsufficientDonation();
    error TransferFailed();
    error InvalidAddress();
    
    // ============================================
    // MODIFIERS
    // ============================================
    
    modifier creatorExists(address creator) {
        if (!influencerNFT.hasProfile(creator)) revert ProfileNotFound();
        _;
    }
    
    modifier cannotSelfInteract(address creator) {
        if (msg.sender == creator) revert SelfInteraction();
        _;
    }
    
    // ============================================
    // CONSTRUCTOR
    // ============================================
    
    constructor(address _nftContract) Ownable(msg.sender) {
        if (_nftContract == address(0)) revert InvalidAddress();
        influencerNFT = IInfluencerNFT(_nftContract);
    }
    
    // ============================================
    // SOCIAL INTERACTION FUNCTIONS
    // ============================================
    
    /**
     * @dev Record a like (one-time per user per creator)
     */
    function recordLike(address creator) 
        external 
        creatorExists(creator)
        cannotSelfInteract(creator)
    {
        uint8 interactions = userInteractions[msg.sender][creator];
        if (interactions & LIKED_FLAG != 0) revert AlreadyInteracted();
        
        userInteractions[msg.sender][creator] = interactions | LIKED_FLAG;
        influencerNFT.updateScore(creator, LIKE_POINTS);
        
        emit InfluenceUpdated(creator, msg.sender, "like", LIKE_POINTS, block.timestamp);
    }
    
    /**
     * @dev Record a comment (one-time per user per creator)
     */
    function recordComment(address creator) 
        external 
        creatorExists(creator)
        cannotSelfInteract(creator)
    {
        uint8 interactions = userInteractions[msg.sender][creator];
        if (interactions & COMMENTED_FLAG != 0) revert AlreadyInteracted();
        
        userInteractions[msg.sender][creator] = interactions | COMMENTED_FLAG;
        influencerNFT.updateScore(creator, COMMENT_POINTS);
        
        emit InfluenceUpdated(creator, msg.sender, "comment", COMMENT_POINTS, block.timestamp);
    }
    
    /**
     * @dev Record a share (one-time per user per creator)
     */
    function recordShare(address creator) 
        external 
        creatorExists(creator)
        cannotSelfInteract(creator)
    {
        uint8 interactions = userInteractions[msg.sender][creator];
        if (interactions & SHARED_FLAG != 0) revert AlreadyInteracted();
        
        userInteractions[msg.sender][creator] = interactions | SHARED_FLAG;
        influencerNFT.updateScore(creator, SHARE_POINTS);
        
        emit InfluenceUpdated(creator, msg.sender, "share", SHARE_POINTS, block.timestamp);
    }
    
    // ============================================
    // DONATION FUNCTION
    // ============================================
    
    /**
     * @dev Donate ETH to creator
     * @param creator Address of the creator
     * 
     * Formula: 1 ETH = 100 points
     * Minimum: 0.001 ETH
     * 
     * Note: 100% of donation goes to creator (no platform fee)
     */
    function donate(address creator) 
        external 
        payable 
        creatorExists(creator)
        nonReentrant
    {
        if (msg.value < MIN_DONATION) revert InsufficientDonation();
        
        // Calculate points
        uint256 points = (msg.value * POINTS_PER_ETH) / 1 ether;
        
        // Update score
        influencerNFT.updateScore(creator, points);
        
        // Transfer to creator (100% of donation)
        (bool success, ) = payable(creator).call{value: msg.value}("");
        if (!success) revert TransferFailed();
        
        // Emit event
        emit InfluenceUpdated(creator, msg.sender, "donation", points, block.timestamp);
    }
    
    // ============================================
    // VIEW FUNCTIONS
    // ============================================
    
    /**
     * @dev Get user's interaction history with creator
     */
    function getUserInteractions(address user, address creator) 
        external 
        view 
        returns (bool hasLiked, bool hasCommented, bool hasShared)
    {
        uint8 interactions = userInteractions[user][creator];
        return (
            interactions & LIKED_FLAG != 0,
            interactions & COMMENTED_FLAG != 0,
            interactions & SHARED_FLAG != 0
        );
    }
    
    /**
     * @dev Check if user has any interaction with creator
     */
    function hasInteracted(address user, address creator) 
        external 
        view 
        returns (bool)
    {
        return userInteractions[user][creator] != 0;
    }
}
