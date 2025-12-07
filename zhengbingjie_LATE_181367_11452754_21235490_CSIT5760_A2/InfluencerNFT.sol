// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Burnable.sol";

/**
 * @title InfluencerNFT
 * @dev This contract implements Problem 2: An NFT-based reputation platform.
 * It uses ERC721 for the creator's profile NFT.
 * It uses AccessControl to manage roles.
 * It tracks an "influence score" for each NFT.
 * It calculates a "tier" (Bronze, Silver, Gold) based on the score.
 */
contract InfluencerNFT is ERC721, ERC721URIStorage, AccessControl, ERC721Burnable {
    // Counter for new token IDs
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    // Define roles
    // ADMIN_ROLE can register new creators (mint NFTs) and assign managers
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    // MANAGER_ROLE can update scores (simulates an oracle or system role)
    bytes32 public constant MANAGER_ROLE = keccak256("MANAGER_ROLE"); 

    // Mapping from Token ID => Influence Score
    mapping(uint256 => uint256) public influenceScores;

    // Tier thresholds
    uint256 public constant TIER_GOLD_THRESHOLD = 100;
    uint256 public constant TIER_SILVER_THRESHOLD = 50;
    // Bronze is default (0-49)


    event InfluenceUpdated(
        uint256 indexed tokenId,
        address indexed creator,
        uint256 newScore,
        string tier
    );

    event CreatorRegistered(
        uint256 indexed tokenId,
        address indexed creator,
        string tokenURI
    );


    constructor() ERC721("Influencer NFT", "INFT") {
        // Grant the deployer the ADMIN_ROLE
        // DEFAULT_ADMIN_ROLE is required by AccessControl to manage other roles
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
        _grantRole(MANAGER_ROLE, msg.sender); // For simplicity, admin is also manager
    }


    /**
     * @dev Registers a new creator by minting them an NFT.
     * Only callable by ADMIN.
     * @param creator The address of the new creator.
     * @param _tokenURI The URI to the creator's metadata (e.g., "ipfs://...")
     */
    function registerCreator(address creator, string memory _tokenURI) 
        public 
        onlyRole(ADMIN_ROLE) 
    {
        uint256 newTokenId = _tokenIdCounter.current();
        
        _safeMint(creator, newTokenId);
        _setTokenURI(newTokenId, _tokenURI); // Set the JSON metadata link
        
        influenceScores[newTokenId] = 0; // Initialize score
        
        _tokenIdCounter.increment();
        
        emit CreatorRegistered(newTokenId, creator, _tokenURI);
    }

    /**
     * @dev Updates the influence score for a creator.
     * Simulates points from likes, shares, donations.
     * Only callable by MANAGER (or an oracle).
     * @param tokenId The ID of the creator's NFT.
     * @param pointsToAdd The number of points to add.
     */
    function updateScore(uint256 tokenId, uint256 pointsToAdd)
        public
        onlyRole(MANAGER_ROLE)
    {
        // Check if the token exists
        require(ownerOf(tokenId) != address(0), "InfluencerNFT: Token does not exist");
        
        uint256 oldScore = influenceScores[tokenId];
        uint256 newScore = oldScore + pointsToAdd;
        
        influenceScores[tokenId] = newScore;
        
        // Emit an event with the new score and tier
        emit InfluenceUpdated(
            tokenId,
            ownerOf(tokenId),
            newScore,
            getTier(tokenId)
        );
    }


    /**
     * @dev Calculates the reputation tier based on the score.
     * This is a 'view' function and does not cost gas to call.
     * @param tokenId The ID of the creator's NFT.
     * @return string The tier name ("Bronze", "Silver", "Gold").
     */
    function getTier(uint256 tokenId) public view returns (string memory) {
        require(ownerOf(tokenId) != address(0), "InfluencerNFT: Token does not exist");
        
        uint256 score = influenceScores[tokenId];
        
        if (score >= TIER_GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= TIER_SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    /**
     * @dev Returns the current score for a given token ID.
     */
    function getScore(uint256 tokenId) public view returns (uint256) {
        require(ownerOf(tokenId) != address(0), "InfluencerNFT: Token does not exist");
        return influenceScores[tokenId];
    }


    /**
     * @dev Required by ERC721URIStorage.
     */
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    /**
     * @dev Required by AccessControl.
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}