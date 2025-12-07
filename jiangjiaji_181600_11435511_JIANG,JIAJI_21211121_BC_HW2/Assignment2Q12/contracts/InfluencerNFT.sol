// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

/**
 * @title InfluencerNFT
 * @dev NFT-based influencer reputation platform with dynamic tier system.
 *      Each creator mints a unique NFT representing their brand identity.
 *      Influence scores determine tier levels (Bronze, Silver, Gold).
 */
contract InfluencerNFT is ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds;

    // Tier thresholds
    uint256 public constant SILVER_THRESHOLD = 100;
    uint256 public constant GOLD_THRESHOLD = 500;

    struct CreatorProfile {
        uint256 tokenId;
        string name;
        string category;
        uint256 influenceScore;
        string tier; // "Bronze", "Silver", "Gold"
        uint256 createdAt;
    }

    // Mapping from creator address to their profile
    mapping(address => CreatorProfile) public creators;
    
    // Mapping from tokenId to creator address
    mapping(uint256 => address) public tokenToCreator;
    
    // Mapping to check if address has minted
    mapping(address => bool) public hasMinted;

    // Events
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId, string name, string category);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierUpgraded(address indexed creator, string oldTier, string newTier);

    constructor() ERC721("InfluencerNFT", "INFNFT") {}

    /**
     * @dev Mint a new creator NFT
     * @param name Creator's name
     * @param category Creator's content category (e.g., "Gaming", "Music", "Art")
     * @param metadataURI IPFS URI pointing to creator's metadata JSON
     */
    function mintCreatorNFT(
        string memory name,
        string memory category,
        string memory metadataURI
    ) external returns (uint256) {
        require(!hasMinted[msg.sender], "Already minted creator NFT");
        require(bytes(name).length > 0, "Name cannot be empty");
        require(bytes(category).length > 0, "Category cannot be empty");

        _tokenIds.increment();
        uint256 newTokenId = _tokenIds.current();

        _safeMint(msg.sender, newTokenId);
        _setTokenURI(newTokenId, metadataURI);

        creators[msg.sender] = CreatorProfile({
            tokenId: newTokenId,
            name: name,
            category: category,
            influenceScore: 0,
            tier: "Bronze",
            createdAt: block.timestamp
        });

        tokenToCreator[newTokenId] = msg.sender;
        hasMinted[msg.sender] = true;

        emit CreatorRegistered(msg.sender, newTokenId, name, category);
        return newTokenId;
    }

    /**
     * @dev Update creator's influence score (only owner/system)
     * @param creator Address of the creator
     * @param points Points to add to influence score
     */
    function updateInfluenceScore(address creator, uint256 points) external onlyOwner {
        require(hasMinted[creator], "Creator not registered");
        
        CreatorProfile storage profile = creators[creator];
        string memory oldTier = profile.tier;
        
        profile.influenceScore += points;
        
        // Update tier based on new score
        string memory newTier = _computeTier(profile.influenceScore);
        profile.tier = newTier;

        emit InfluenceUpdated(creator, profile.influenceScore, newTier);

        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierUpgraded(creator, oldTier, newTier);
        }
    }

    /**
     * @dev Compute tier based on influence score
     * @param score Current influence score
     * @return Tier string ("Bronze", "Silver", "Gold")
     */
    function _computeTier(uint256 score) internal pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    /**
     * @dev Get creator profile information
     * @param creator Address of the creator
     * @return CreatorProfile struct
     */
    function getCreatorProfile(address creator) external view returns (CreatorProfile memory) {
        require(hasMinted[creator], "Creator not registered");
        return creators[creator];
    }

    /**
     * @dev Get creator's current tier
     * @param creator Address of the creator
     * @return Current tier string
     */
    function getCreatorTier(address creator) external view returns (string memory) {
        require(hasMinted[creator], "Creator not registered");
        return creators[creator].tier;
    }

    /**
     * @dev Get total number of creators
     * @return Total minted NFTs
     */
    function getTotalCreators() external view returns (uint256) {
        return _tokenIds.current();
    }

    /**
     * @dev Override transfer functions to make NFTs soulbound (optional - currently transferable)
     * Uncomment the following to make NFTs non-transferable
     */
    // function _beforeTokenTransfer(
    //     address from,
    //     address to,
    //     uint256 tokenId,
    //     uint256 batchSize
    // ) internal virtual override {
    //     require(from == address(0), "Token is soulbound and cannot be transferred");
    //     super._beforeTokenTransfer(from, to, tokenId, batchSize);
    // }
}
