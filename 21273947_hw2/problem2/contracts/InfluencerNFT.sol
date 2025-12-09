// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";
import "@openzeppelin/contracts/utils/Base64.sol";

/**
 * @title InfluencerNFT
 * @dev ERC-721 NFT representing creator profiles with dynamic reputation tiers
 */
contract InfluencerNFT is ERC721, Ownable {
    using Strings for uint256;
    
    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;
    
    // Token counter
    uint256 private _tokenIdCounter;
    
    // NFT metadata structure
    struct CreatorProfile {
        string creatorName;
        string category;
        string avatarURI;
        uint256 influenceScore;
        string currentTier;
        uint256 createdAt;
    }
    
    // Mappings
    mapping(uint256 => CreatorProfile) public creatorProfiles;
    mapping(address => uint256) public creatorToTokenId;
    mapping(address => bool) public registeredCreators;
    
    // Events
    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string creatorName,
        string category,
        string avatarURI
    );
    
    event TierUpdated(
        uint256 indexed tokenId,
        uint256 newScore,
        string oldTier,
        string newTier
    );
    
    // Reputation manager contract address
    address public reputationManager;
    
    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Caller is not reputation manager");
        _;
    }
    
    constructor() ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {}
    
    /**
     * @dev Set the reputation manager contract address
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
    }
    
    /**
     * @dev Register a new creator and mint NFT
     */
    function registerCreator(
        string memory _creatorName,
        string memory _category,
        string memory _avatarURI
    ) external returns (uint256) {
        require(!registeredCreators[msg.sender], "Creator already registered");
        
        _tokenIdCounter++;
        uint256 newTokenId = _tokenIdCounter;
        
        // Mint NFT
        _mint(msg.sender, newTokenId);
        
        // Create profile
        creatorProfiles[newTokenId] = CreatorProfile({
            creatorName: _creatorName,
            category: _category,
            avatarURI: _avatarURI,
            influenceScore: 0,
            currentTier: "None",
            createdAt: block.timestamp
        });
        
        creatorToTokenId[msg.sender] = newTokenId;
        registeredCreators[msg.sender] = true;
        
        emit CreatorRegistered(
            msg.sender,
            newTokenId,
            _creatorName,
            _category,
            _avatarURI
        );
        
        return newTokenId;
    }
    
    /**
     * @dev Update influence score (only callable by reputation manager)
     */
    function updateInfluenceScore(
        address _creator,
        uint256 _newScore
    ) external onlyReputationManager {
        uint256 tokenId = creatorToTokenId[_creator];
        require(_exists(tokenId), "Token does not exist");
        
        CreatorProfile storage profile = creatorProfiles[tokenId];
        string memory oldTier = profile.currentTier;
        
        profile.influenceScore = _newScore;
        string memory newTier = _calculateTier(_newScore);
        profile.currentTier = newTier;
        
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierUpdated(tokenId, _newScore, oldTier, newTier);
        }
    }
    
    /**
     * @dev Calculate tier based on score
     */
    function _calculateTier(uint256 _score) internal pure returns (string memory) {
        if (_score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (_score >= SILVER_THRESHOLD) {
            return "Silver";
        } else if (_score >= BRONZE_THRESHOLD) {
            return "Bronze";
        } else {
            return "None";
        }
    }
    
    /**
     * @dev Get token URI with metadata
     */
    function tokenURI(uint256 tokenId) 
        public 
        view 
        virtual 
        override 
        returns (string memory) 
    {
        require(_exists(tokenId), "URI query for nonexistent token");
        
        CreatorProfile memory profile = creatorProfiles[tokenId];
        
        string memory attributes = string(abi.encodePacked(
            '{"trait_type": "Creator", "value": "', profile.creatorName, '"},',
            '{"trait_type": "Category", "value": "', profile.category, '"},',
            '{"trait_type": "Score", "value": ', profile.influenceScore.toString(), '},',
            '{"trait_type": "Tier", "value": "', profile.currentTier, '"}'
        ));
        
        string memory metadata = string(abi.encodePacked(
            '{"name": "', profile.creatorName, ' Profile NFT",',
            '"description": "Influencer Reputation NFT",',
            '"image": "', profile.avatarURI, '",',
            '"attributes": [', attributes, ']}'
        ));
        
        return string(
            abi.encodePacked(
                "data:application/json;base64,",
                Base64.encode(bytes(metadata))
            )
        );
    }
    
    /**
     * @dev Get creator profile by address
     */
    function getCreatorProfile(address _creator) 
        external 
        view 
        returns (CreatorProfile memory) 
    {
        uint256 tokenId = creatorToTokenId[_creator];
        require(_exists(tokenId), "Creator not registered");
        return creatorProfiles[tokenId];
    }
    
    /**
     * @dev Check if token exists
     */
    function _exists(uint256 tokenId) internal view returns (bool) {
        return _ownerOf(tokenId) != address(0);
    }
}