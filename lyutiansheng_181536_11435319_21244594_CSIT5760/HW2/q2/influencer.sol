// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";

/**
 * @title InfluencerNFT
 * @dev NFT contract for creator registration and influence management
 */
contract InfluencerNFT is ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds;

    // Creator information structure
    struct CreatorInfo {
        string name;
        string category;
        uint256 influenceScore;
        string tier;
        uint256 createdAt;
    }

    // Tier threshold structure
    struct TierThreshold {
        uint256 bronze;
        uint256 silver;
        uint256 gold;
        uint256 platinum;
    }

    // Event definitions
    event CreatorRegistered(
        uint256 indexed tokenId,
        address indexed creator,
        string name,
        string category,
        string tokenURI
    );
    
    event TierUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string oldTier,
        string newTier
    );

    // Mappings and state variables
    mapping(uint256 => CreatorInfo) public creatorInfo;
    mapping(address => uint256) public creatorTokenId;
    TierThreshold public tierThresholds;

    // Reputation manager contract address
    address public reputationManager;

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Only ReputationManager can call");
        _;
    }

    constructor() ERC721("InfluencerNFT", "INF") {
        // Set tier thresholds
        tierThresholds = TierThreshold({
            bronze: 100,
            silver: 500,
            gold: 2000,
            platinum: 10000
        });
    }

    /**
     * @dev Set the reputation manager contract address
     */
    function setReputationManager(address _manager) external onlyOwner {
        reputationManager = _manager;
    }

    /**
     * @dev Register a creator and mint NFT
     */
    function registerCreator(
        string memory name,
        string memory category,
        string memory tokenURI
    ) external returns (uint256) {
        require(creatorTokenId[msg.sender] == 0, "Creator already registered");
        require(bytes(name).length > 0, "Name cannot be empty");
        require(bytes(category).length > 0, "Category cannot be empty");

        _tokenIds.increment();
        uint256 newTokenId = _tokenIds.current();

        _mint(msg.sender, newTokenId);
        _setTokenURI(newTokenId, tokenURI);

        // Initialize creator information
        creatorInfo[newTokenId] = CreatorInfo({
            name: name,
            category: category,
            influenceScore: 0,
            tier: "Bronze",
            createdAt: block.timestamp
        });

        creatorTokenId[msg.sender] = newTokenId;

        emit CreatorRegistered(newTokenId, msg.sender, name, category, tokenURI);
        return newTokenId;
    }

    /**
     * @dev Update influence score (only callable by reputation manager)
     */
    function updateInfluenceScore(
        address creator,
        uint256 newScore
    ) external onlyReputationManager returns (string memory) {
        uint256 tokenId = creatorTokenId[creator];
        require(tokenId != 0, "Creator not registered");

        CreatorInfo storage info = creatorInfo[tokenId];
        uint256 oldScore = info.influenceScore;
        string memory oldTier = info.tier;

        info.influenceScore = newScore;
        info.tier = calculateTier(newScore);

        if (keccak256(bytes(oldTier)) != keccak256(bytes(info.tier))) {
            emit TierUpdated(creator, oldScore, newScore, oldTier, info.tier);
        }

        return info.tier;
    }

    /**
     * @dev Calculate tier based on score
     */
    function calculateTier(uint256 score) public view returns (string memory) {
        if (score >= tierThresholds.platinum) return "Platinum";
        if (score >= tierThresholds.gold) return "Gold";
        if (score >= tierThresholds.silver) return "Silver";
        return "Bronze";
    }

    /**
     * @dev Get creator information
     */
    function getCreatorInfo(address creator) external view returns (CreatorInfo memory) {
        uint256 tokenId = creatorTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        return creatorInfo[tokenId];
    }

    /**
     * @dev Get total number of creators
     */
    function getTotalCreators() external view returns (uint256) {
        return _tokenIds.current();
    }
}