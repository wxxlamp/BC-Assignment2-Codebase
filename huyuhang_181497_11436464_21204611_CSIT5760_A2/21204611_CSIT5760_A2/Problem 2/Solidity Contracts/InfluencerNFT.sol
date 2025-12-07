// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title InfluencerNFT
 * @dev ERC-721 contract for creating and managing creator profile NFTs
 * @notice Each creator can mint one NFT representing their brand identity
 */
contract InfluencerNFT is ERC721, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds;
    
    /**
     * @dev Creator profile data structure
     * @param name Creator name
     * @param category Content category (e.g., Technology, Art, Gaming)
     * @param metadataURI IPFS URI pointing to metadata
     * @param influenceScore Current influence score
     * @param currentTier Current tier (Bronze/Silver/Gold)
     */
    struct CreatorProfile {
        string name;
        string category;
        string metadataURI;
        uint256 influenceScore;
        string currentTier;
    }
    
    // Store all creator profiles
    mapping(uint256 => CreatorProfile) public creatorProfiles;
    
    // Map creator address to their NFT tokenId
    mapping(address => uint256) public creatorToTokenId;
    
    // Reputation manager contract address (only this contract can update scores)
    address public reputationManager;
    
    /**
     * @dev Emitted when an NFT is successfully minted
     * @param creator Creator address
     * @param tokenId Minted NFT tokenId
     * @param name Creator name
     * @param category Content category
     * @param metadataURI Metadata URI
     */
    event NFTMinted(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string metadataURI
    );
    
    /**
     * @dev Emitted when a creator's tier is updated
     * @param tokenId NFT tokenId
     * @param oldTier Previous tier
     * @param newTier New tier
     * @param influenceScore Current influence score
     */
    event TierUpdated(
        uint256 indexed tokenId,
        string oldTier,
        string newTier,
        uint256 influenceScore
    );
    
    /**
     * @dev Emitted when a creator's influence score is updated
     * @param tokenId NFT tokenId
     * @param oldScore Previous score
     * @param newScore New score
     */
    event ScoreUpdated(
        uint256 indexed tokenId,
        uint256 oldScore,
        uint256 newScore
    );
    
    /**
     * @dev Constructor
     * @param _reputationManager Reputation manager contract address
     */
    constructor(address _reputationManager) ERC721("InfluencerNFT", "INF") {
        reputationManager = _reputationManager;
    }
    
    /**
     * @dev Mint a creator profile NFT
     * @param name Creator name
     * @param category Content category
     * @param metadataURI IPFS URI pointing to metadata
     * @return Newly minted NFT tokenId
     */
    function mintNFT(
        string memory name,
        string memory category,
        string memory metadataURI
    ) external returns (uint256) {
        // Check if creator is already registered
        require(creatorToTokenId[msg.sender] == 0, "InfluencerNFT: Creator already registered");
        require(bytes(name).length > 0, "InfluencerNFT: Name cannot be empty");
        require(bytes(category).length > 0, "InfluencerNFT: Category cannot be empty");
        require(bytes(metadataURI).length > 0, "InfluencerNFT: Metadata URI cannot be empty");
        
        _tokenIds.increment();
        uint256 newTokenId = _tokenIds.current();
        
        // Mint NFT to creator
        _mint(msg.sender, newTokenId);
        
        // Initialize creator profile
        creatorProfiles[newTokenId] = CreatorProfile({
            name: name,
            category: category,
            metadataURI: metadataURI,
            influenceScore: 0,
            currentTier: "Bronze"
        });
        
        // Set address to tokenId mapping
        creatorToTokenId[msg.sender] = newTokenId;
        
        // Emit NFT minting event
        emit NFTMinted(msg.sender, newTokenId, name, category, metadataURI);
        
        return newTokenId;
    }
    
    /**
     * @dev Update creator tier and score (can only be called by reputation manager)
     * @param tokenId NFT tokenId
     * @param newTier New tier
     * @param newScore New score
     */
    function updateTierAndScore(uint256 tokenId, string memory newTier, uint256 newScore) external {
        require(msg.sender == reputationManager, "InfluencerNFT: Only reputation manager can update");
        require(_exists(tokenId), "InfluencerNFT: Token does not exist");
        
        CreatorProfile storage profile = creatorProfiles[tokenId];
        string memory oldTier = profile.currentTier;
        uint256 oldScore = profile.influenceScore;
        
        // Update score and tier
        profile.influenceScore = newScore;
        profile.currentTier = newTier;
        
        // Emit events
        emit TierUpdated(tokenId, oldTier, newTier, newScore);
        emit ScoreUpdated(tokenId, oldScore, newScore);
    }
    
    /**
     * @dev Get creator profile information
     * @param tokenId NFT tokenId
     * @return Creator profile structure
     */
    function getCreatorProfile(uint256 tokenId) external view returns (CreatorProfile memory) {
        require(_exists(tokenId), "InfluencerNFT: Token does not exist");
        return creatorProfiles[tokenId];
    }
    
    /**
     * @dev Get NFT tokenId by creator address
     * @param creator Creator address
     * @return Corresponding NFT tokenId, returns 0 if not registered
     */
    function getTokenIdByCreator(address creator) external view returns (uint256) {
        return creatorToTokenId[creator];
    }
    
    /**
     * @dev Set reputation manager contract address (can only be called by owner)
     * @param _reputationManager New reputation manager contract address
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        require(_reputationManager != address(0), "InfluencerNFT: Invalid address");
        reputationManager = _reputationManager;
    }
}