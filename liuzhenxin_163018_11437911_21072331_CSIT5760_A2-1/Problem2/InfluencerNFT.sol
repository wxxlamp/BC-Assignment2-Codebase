// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    // Creator information structure
    struct CreatorInfo {
        string name;
        string category;
        uint256 influenceScore;
        string tier;
        uint256 createdAt;
    }

    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 1000;

    // Mappings
    mapping(address => CreatorInfo) public creators;
    mapping(uint256 => address) public tokenToCreator;
    mapping(address => uint256) public creatorToToken;

    // Event definitions
    event CreatorRegistered(
        address indexed creator,
        uint256 tokenId,
        string name,
        string category,
        string tokenURI
    );
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier,
        uint256 timestamp
    );
    event TierPromoted(
        address indexed creator,
        string oldTier,
        string newTier,
        uint256 timestamp
    );

    constructor() ERC721("InfluencerNFT", "INF") {}

    // Creator registration and NFT minting
    function registerCreator(
        string memory name,
        string memory category,
        string memory tokenURI
    ) external returns (uint256) {
        require(bytes(name).length > 0, "Name cannot be empty");
        require(bytes(category).length > 0, "Category cannot be empty");
        require(creatorToToken[msg.sender] == 0, "Creator already registered");

        _tokenIdCounter.increment();
        uint256 tokenId = _tokenIdCounter.current();

        _mint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI);

        // Initialize creator information
        creators[msg.sender] = CreatorInfo({
            name: name,
            category: category,
            influenceScore: 0,
            tier: "Bronze",
            createdAt: block.timestamp
        });

        tokenToCreator[tokenId] = msg.sender;
        creatorToToken[msg.sender] = tokenId;

        emit CreatorRegistered(msg.sender, tokenId, name, category, tokenURI);
        return tokenId;
    }

    // Update influence score (only authorized addresses can call)
    function updateScore(address creator, uint256 points) external onlyOwner {
        require(creatorToToken[creator] != 0, "Creator not registered");
        
        CreatorInfo storage creatorInfo = creators[creator];
        string memory oldTier = creatorInfo.tier;
        
        // Update score
        creatorInfo.influenceScore += points;
        
        // Calculate new tier
        string memory newTier = calculateTier(creatorInfo.influenceScore);
        creatorInfo.tier = newTier;

        emit InfluenceUpdated(creator, creatorInfo.influenceScore, newTier, block.timestamp);
        
        // If tier promoted, emit additional event
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierPromoted(creator, oldTier, newTier, block.timestamp);
        }
    }

    // Calculate tier based on score
    function calculateTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    // Get creator information
    function getCreatorInfo(address creator) external view returns (CreatorInfo memory) {
        return creators[creator];
    }

    // Override functions to support ERC721URIStorage
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}