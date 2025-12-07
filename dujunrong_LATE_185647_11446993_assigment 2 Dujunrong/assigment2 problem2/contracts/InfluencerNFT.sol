// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title InfluencerNFT
 * @author Du Jun Rong
 * @dev ERC-721 NFT representing creator brand identity with dynamic influence metrics.
 * Each creator mints a unique NFT that stores their profile metadata and influence score.
 */
contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    using Strings for uint256;
    
    /// @dev Counter for token IDs
    uint256 private _tokenIdCounter;
    
    /// @dev Influence tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 0;
    uint256 public constant SILVER_THRESHOLD = 1000;
    uint256 public constant GOLD_THRESHOLD = 5000;
    uint256 public constant PLATINUM_THRESHOLD = 10000;
    uint256 public constant DIAMOND_THRESHOLD = 50000;
    
    /// @dev Tier names
    enum Tier { Bronze, Silver, Gold, Platinum, Diamond }
    
    /// @dev Creator profile structure
    struct CreatorProfile {
        string name;
        string category;
        uint256 influenceScore;
        Tier currentTier;
        uint256 registrationTime;
        bool exists;
    }
    
    /// @dev Mapping from creator address to their profile
    mapping(address => CreatorProfile) public creatorProfiles;
    
    /// @dev Mapping from creator address to their token ID
    mapping(address => uint256) public creatorToTokenId;
    
    /// @dev Mapping from token ID to creator address
    mapping(uint256 => address) public tokenIdToCreator;
    
    /// @dev Authorized addresses that can update influence scores
    mapping(address => bool) public authorizedManagers;
    
    /// @notice Event emitted when a creator registers and mints their NFT
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId, string name, string category);
    
    /// @notice Event emitted when influence score is updated
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    
    /// @notice Event emitted when a creator's tier is upgraded
    event TierUpgraded(address indexed creator, string oldTier, string newTier, uint256 score);
    
    /// @notice Event emitted when a manager is authorized/deauthorized
    event ManagerAuthorizationChanged(address indexed manager, bool authorized);
    
    /**
     * @dev Constructor
     */
    constructor() ERC721("InfluencerNFT", "INFT") Ownable(msg.sender) {
        _tokenIdCounter = 1; // Start from 1
    }
    
    /**
     * @notice Register as a creator and mint a profile NFT
     * @param name Creator's display name
     * @param category Creator's content category (e.g., "Gaming", "Fashion", "Tech")
     * @param metadataURI IPFS or HTTP URI pointing to creator's avatar and metadata JSON
     */
    function registerCreator(
        string memory name,
        string memory category,
        string memory metadataURI
    ) external returns (uint256) {
        require(!creatorProfiles[msg.sender].exists, "InfluencerNFT: creator already registered");
        require(bytes(name).length > 0, "InfluencerNFT: name cannot be empty");
        require(bytes(category).length > 0, "InfluencerNFT: category cannot be empty");
        
        uint256 tokenId = _tokenIdCounter++;
        
        // Mint NFT to creator
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataURI);
        
        // Create profile
        creatorProfiles[msg.sender] = CreatorProfile({
            name: name,
            category: category,
            influenceScore: 0,
            currentTier: Tier.Bronze,
            registrationTime: block.timestamp,
            exists: true
        });
        
        creatorToTokenId[msg.sender] = tokenId;
        tokenIdToCreator[tokenId] = msg.sender;
        
        emit CreatorRegistered(msg.sender, tokenId, name, category);
        emit InfluenceUpdated(msg.sender, 0, "Bronze");
        
        return tokenId;
    }
    
    /**
     * @notice Update a creator's influence score (only callable by authorized managers)
     * @param creator The creator's address
     * @param points Points to add to the creator's influence score
     */
    function updateInfluenceScore(address creator, uint256 points) external {
        require(authorizedManagers[msg.sender] || msg.sender == owner(), 
                "InfluencerNFT: caller not authorized");
        require(creatorProfiles[creator].exists, "InfluencerNFT: creator not registered");
        
        CreatorProfile storage profile = creatorProfiles[creator];
        uint256 oldScore = profile.influenceScore;
        Tier oldTier = profile.currentTier;
        
        profile.influenceScore += points;
        
        // Check for tier upgrade
        Tier newTier = calculateTier(profile.influenceScore);
        if (newTier != oldTier) {
            profile.currentTier = newTier;
            emit TierUpgraded(creator, tierToString(oldTier), tierToString(newTier), profile.influenceScore);
        }
        
        emit InfluenceUpdated(creator, profile.influenceScore, tierToString(newTier));
    }
    
    /**
     * @notice Calculate tier based on influence score
     * @param score The influence score
     * @return The corresponding tier
     */
    function calculateTier(uint256 score) public pure returns (Tier) {
        if (score >= DIAMOND_THRESHOLD) return Tier.Diamond;
        if (score >= PLATINUM_THRESHOLD) return Tier.Platinum;
        if (score >= GOLD_THRESHOLD) return Tier.Gold;
        if (score >= SILVER_THRESHOLD) return Tier.Silver;
        return Tier.Bronze;
    }
    
    /**
     * @notice Convert tier enum to string
     * @param tier The tier enum value
     * @return String representation of the tier
     */
    function tierToString(Tier tier) public pure returns (string memory) {
        if (tier == Tier.Diamond) return "Diamond";
        if (tier == Tier.Platinum) return "Platinum";
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        return "Bronze";
    }
    
    /**
     * @notice Get creator profile information
     * @param creator The creator's address
     * @return name Creator's name
     * @return category Creator's category
     * @return influenceScore Current influence score
     * @return tier Current tier as string
     * @return registrationTime Registration timestamp
     */
    function getCreatorProfile(address creator) external view returns (
        string memory name,
        string memory category,
        uint256 influenceScore,
        string memory tier,
        uint256 registrationTime
    ) {
        require(creatorProfiles[creator].exists, "InfluencerNFT: creator not registered");
        CreatorProfile memory profile = creatorProfiles[creator];
        return (
            profile.name,
            profile.category,
            profile.influenceScore,
            tierToString(profile.currentTier),
            profile.registrationTime
        );
    }
    
    /**
     * @notice Authorize or deauthorize a manager to update influence scores
     * @param manager The address to authorize/deauthorize
     * @param authorized True to authorize, false to deauthorize
     */
    function setAuthorizedManager(address manager, bool authorized) external onlyOwner {
        authorizedManagers[manager] = authorized;
        emit ManagerAuthorizationChanged(manager, authorized);
    }
    
    /**
     * @notice Override to prevent NFT transfers (soulbound)
     * @dev Creators cannot transfer their profile NFTs to maintain identity integrity
     */
    function _update(address to, uint256 tokenId, address auth) internal virtual override returns (address) {
        address from = _ownerOf(tokenId);
        
        // Allow minting (from == address(0)) but prevent transfers
        if (from != address(0) && to != address(0)) {
            revert("InfluencerNFT: profile NFTs are soulbound and cannot be transferred");
        }
        
        return super._update(to, tokenId, auth);
    }
    
    /**
     * @dev Override required by Solidity for multiple inheritance
     */
    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }
    
    /**
     * @dev Override required by Solidity for multiple inheritance
     */
    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
