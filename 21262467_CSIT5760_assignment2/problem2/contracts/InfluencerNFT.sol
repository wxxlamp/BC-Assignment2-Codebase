// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "./ReputationManager.sol"; // Import Reputation Manager interface

/**
 * @title InfluencerNFT
 * @dev Creator profile NFT based on ERC-721, stores brand identity metadata, associates influence tiers
 */
contract InfluencerNFT is ERC721, Ownable, ReentrancyGuard {
    // Creator metadata structure
    struct CreatorMetadata {
        string name;       // Creator name
        string category;   // Field category (e.g. Technology, Fashion, Gaming)
        string avatarURI;  // Avatar IPFS URI (off-chain storage for large files)
        uint256 tokenId;   // Associated NFT ID
    }

    // State variables
    uint256 private _nextTokenId; // Next available NFT ID
    ReputationManager public reputationManager; // Associated Reputation Manager contract
    mapping(address => CreatorMetadata) public creatorProfiles; // Address → Creator metadata
    mapping(address => bool) public isRegistered; // Address → Registration status

    // Event: Creator registered and NFT minted
    event CreatorRegistered(
        address indexed creator,
        uint256 tokenId,
        string name,
        string category,
        string avatarURI
    );

    /**
     * @dev Constructor: Initialize ERC-721 name, symbol, associate Reputation Manager
     * @param _reputationManager Address of Reputation Manager contract
     */
    constructor(address _reputationManager) ERC721("InfluencerProfileNFT", "INFT") Ownable(msg.sender) {
        require(_reputationManager != address(0), "Invalid ReputationManager address");
        reputationManager = ReputationManager(_reputationManager);
        _nextTokenId = 1; // NFT ID starts from 1
    }

    /**
     * @dev Creator registers and mints profile NFT (only unregistered addresses can call)
     * @param name Creator name
     * @param category Field category
     * @param avatarURI Avatar IPFS URI (e.g. ipfs://QmXYZ...)
     */
    function registerCreator(
        string calldata name,
        string calldata category,
        string calldata avatarURI
    ) external nonReentrant returns (uint256) {
        require(!isRegistered[msg.sender], "Creator already registered");
        require(bytes(name).length > 0 && bytes(category).length > 0, "Name/category cannot be empty");
        require(bytes(avatarURI).length > 0, "Avatar URI cannot be empty");

        // Mint NFT
        uint256 tokenId = _nextTokenId++;
        _safeMint(msg.sender, tokenId);

        // Store creator metadata
        creatorProfiles[msg.sender] = CreatorMetadata({
            name: name,
            category: category,
            avatarURI: avatarURI,
            tokenId: tokenId
        });
        isRegistered[msg.sender] = true;

        // Emit event
        emit CreatorRegistered(msg.sender, tokenId, name, category, avatarURI);
        return tokenId;
    }

    /**
     * @dev Override ERC-721 tokenURI: Return off-chain IPFS metadata (dynamically includes influence tier)
     * @param tokenId NFT ID
     * @return Metadata IPFS URI
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId); // Check NFT ownership
        address creator = ownerOf(tokenId);
        // Get current score and tier from Reputation Manager
        uint256 influenceScore = reputationManager.creatorScores(creator);
        string memory tier = getTier(influenceScore);

        // Metadata JSON stored on IPFS, return URI here (need to upload JSON to IPFS in actual deployment)
        return string(abi.encodePacked(
            "ipfs://QmZk.../metadata_", // Replace with your IPFS folder CID
            Strings.toString(tokenId),
            ".json?score=",
            Strings.toString(influenceScore),
            "&tier=",
            tier
        ));
    }

    /**
     * @dev Calculate tier based on influence score (public queryable)
     * @param score Influence score
     * @return Tier (Bronze/Silver/Gold)
     */
    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= 500) return "Gold";
        if (score >= 100) return "Silver";
        return "Bronze";
    }

    /**
     * @dev Only owner can update Reputation Manager address (emergency case)
     * @param _newReputationManager New Reputation Manager address
     */
    function updateReputationManager(address _newReputationManager) external onlyOwner {
        require(_newReputationManager != address(0), "Invalid address");
        reputationManager = ReputationManager(_newReputationManager);
    }
}