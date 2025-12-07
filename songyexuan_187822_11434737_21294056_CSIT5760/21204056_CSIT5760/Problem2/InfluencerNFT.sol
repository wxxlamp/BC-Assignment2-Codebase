// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// Import OpenZeppelin contracts
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.3/contracts/token/ERC721/ERC721.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.3/contracts/access/Ownable.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.3/contracts/utils/Counters.sol";

/**
 * @title InfluencerNFT
 * @dev Creator NFT contract managing creator profiles and basic information
 */
contract InfluencerNFT is ERC721, Ownable {
    using Counters for Counters.Counter;
    
    Counters.Counter private _tokenIdCounter;
    
    // Creator information structure
    struct CreatorInfo {
        string creatorName;
        string category;
        string avatarURI;
        uint256 influenceScore;
        string currentTier;
        address creatorAddress;
    }
    
    // Mapping: tokenId -> creator information
    mapping(uint256 => CreatorInfo) public creatorProfiles;
    
    // Mapping: creator address -> tokenId
    mapping(address => uint256) public creatorToTokenId;
    
    // Events
    event CreatorRegistered(
        address indexed creator, 
        uint256 tokenId, 
        string creatorName, 
        string category
    );
    event ProfileUpdated(
        uint256 tokenId, 
        string newAvatarURI
    );
    
    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 1000;
    
    // Reputation manager contract address
    address public reputationManager;
    
    /**
     * @dev Constructor
     */
    constructor() ERC721("InfluencerProfile", "INFL") {}
    
    /**
     * @dev Set reputation manager contract
     * @param _reputationManager Reputation manager address
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
    }
    
    /**
     * @dev Creator registration and NFT minting
     * @param creatorName Creator name
     * @param category Content category
     * @param avatarURI Avatar metadata URI
     */
    function registerCreator(
        string memory creatorName,
        string memory category,
        string memory avatarURI
    ) external {
        require(creatorToTokenId[msg.sender] == 0, "Creator already registered");
        require(bytes(creatorName).length > 0, "Creator name cannot be empty");
        
        _tokenIdCounter.increment();
        uint256 newTokenId = _tokenIdCounter.current();
        
        // Mint NFT to creator
        _mint(msg.sender, newTokenId);
        
        // Create creator profile
        creatorProfiles[newTokenId] = CreatorInfo({
            creatorName: creatorName,
            category: category,
            avatarURI: avatarURI,
            influenceScore: 0,
            currentTier: "Bronze",
            creatorAddress: msg.sender
        });
        
        creatorToTokenId[msg.sender] = newTokenId;
        
        emit CreatorRegistered(msg.sender, newTokenId, creatorName, category);
    }
    
    /**
     * @dev Update creator score (only callable by reputation manager)
     * @param creator Creator address
     * @param newScore New score
     * @param newTier New tier
     */
    function updateCreatorScore(
        address creator,
        uint256 newScore,
        string memory newTier
    ) external {
        require(msg.sender == reputationManager, "Only ReputationManager can update score");
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        
        creatorProfiles[tokenId].influenceScore = newScore;
        creatorProfiles[tokenId].currentTier = newTier;
    }
    
    /**
     * @dev Get creator information
     * @param creator Creator address
     */
    function getCreatorInfo(address creator) external view returns (
        string memory creatorName,
        string memory category,
        string memory avatarURI,
        uint256 influenceScore,
        string memory currentTier,
        uint256 tokenId
    ) {
        tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        
        CreatorInfo memory info = creatorProfiles[tokenId];
        return (
            info.creatorName,
            info.category,
            info.avatarURI,
            info.influenceScore,
            info.currentTier,
            tokenId
        );
    }
    
    /**
     * @dev Override tokenURI function to return NFT metadata
     * @param tokenId NFT ID
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_exists(tokenId), "Token does not exist");
        
        CreatorInfo memory info = creatorProfiles[tokenId];
        
        // In production, this should return a complete metadata JSON pointing to IPFS
        // Here we return a simplified metadata URI
        return info.avatarURI;
    }
    
    /**
     * @dev Get current token count
     */
    function getTotalCreators() external view returns (uint256) {
        return _tokenIdCounter.current();
    }
}