// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";

/**
 * @title InfluencerNFT
 * @notice ERC-721 NFT for creator identities
 */
contract InfluencerNFT is ERC721URIStorage {
    // Counter for token IDs
    uint256 private _tokenIdCounter;

    // Mapping to track if a creator has already minted an NFT
    mapping(address => bool) public hasNft;

    // Mapping from creator address to their token ID
    mapping(address => uint256) public creatorToTokenId;

    // Reference to the ReputationManager contract
    IReputationManager public reputationManager;

    // Events
    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string uri
    );

    event TierAnnounced(
        address indexed creator,
        string tier
    );

    event MetadataUpdated(
        uint256 indexed tokenId,
        string newUri
    );

    /**
     * @notice Constructor
     * @param _reputationManager ReputationManager contract address
     */
    constructor(address _reputationManager) ERC721("InfluencerNFT", "INFT") {
        require(_reputationManager != address(0), "Invalid ReputationManager address");
        reputationManager = IReputationManager(_reputationManager);
        _tokenIdCounter = 1; // Start token IDs from 1
    }

    /**
     * @notice Register creator and mint NFT
     * @param uri Metadata URI for the NFT
     */
    function registerCreator(string memory uri) external {
        require(!hasNft[msg.sender], "Already registered");
        require(bytes(uri).length > 0, "URI cannot be empty");

        // Get current token ID and increment counter
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;

        // Mark creator as registered
        hasNft[msg.sender] = true;
        creatorToTokenId[msg.sender] = tokenId;

        // Mint NFT to creator
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, uri);

        // Emit registration event
        emit CreatorRegistered(msg.sender, tokenId, uri);

        // Query and announce initial tier
        string memory tier = reputationManager.getTier(msg.sender);
        emit TierAnnounced(msg.sender, tier);
    }

    /**
     * @notice Update metadata URI
     * @param tokenId Token ID
     * @param newUri New metadata URI
     */
    function updateMetadata(uint256 tokenId, string memory newUri) external {
        require(ownerOf(tokenId) == msg.sender, "Not token owner");
        require(bytes(newUri).length > 0, "URI cannot be empty");

        _setTokenURI(tokenId, newUri);
        emit MetadataUpdated(tokenId, newUri);
    }

    /**
     * @notice Get token ID for creator
     * @param creator Creator address
     * @return Token ID (0 if not registered)
     */
    function getCreatorTokenId(address creator) external view returns (uint256) {
        return creatorToTokenId[creator];
    }
}

/**
 * @notice ReputationManager interface
 */
interface IReputationManager {
    function getTier(address creator) external view returns (string memory);
}
