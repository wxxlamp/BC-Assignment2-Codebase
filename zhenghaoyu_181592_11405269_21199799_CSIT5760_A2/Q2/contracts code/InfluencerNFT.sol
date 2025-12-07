// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * InfluencerNFT
 * - ERC-721 logic + metadata, tier computation, event logging
 */

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "./ReputationManager.sol";

contract InfluencerNFT is ERC721, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    // creator => tokenId (enforce 1:1)
    mapping(address => uint256) public creatorToken;
    // tokenId => IPFS metadata URI
    mapping(uint256 => string) private _tokenURIs;

    // Reference to ReputationManager contract for score and tier data
    ReputationManager public reputation;
    uint256 private _nextId = 1; // Id to be increnment when new creator join

    event ProfileMinted(address indexed creator, uint256 indexed tokenId, string uri);
    event ProfileUriUpdated(uint256 indexed tokenId, string newUri);

    // Constructor 
    /// @param reputationManager address of deployed ReputationManager contract to link for reputation data
    constructor(address reputationManager) ERC721("ZHYInfluencerBrandIdentity", "ZHYIBI") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        reputation = ReputationManager(reputationManager);
    }

    /// Required override because both ERC721 and AccessControl implement supportsInterface. 
    /// This function resolves the inheritance conflict and ensures correct interface detection.
    function supportsInterface(bytes4 interfaceId) public view override(ERC721, AccessControl) returns (bool){
        return super.supportsInterface(interfaceId);
    }

    /// @notice Mint a profile NFT for a registered creator
    /// @param creator The address of creator
    /// @param uri The uri of meta data of the NFT (ipfs://...)
    function mintProfile(address creator, string calldata uri) external onlyRole(MINTER_ROLE) {
        require(creator != address(0), "Invalid creator");
        require(creatorToken[creator] == 0, "Profile exists");
        require(reputation.isRegistered(creator), "Creator not registered");

        uint256 tokenId = _nextId++;
        creatorToken[creator] = tokenId;

        _safeMint(creator, tokenId);
        _tokenURIs[tokenId] = uri;
        emit ProfileMinted(creator, tokenId, uri);
    }

    /// @notice Returns the metadata URI for a given NFT
    /// @param tokenId The unique identifier of the NFT
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(ownerOf(tokenId) != address(0), "Nonexistent token");
        return _tokenURIs[tokenId];
    }

    /// @notice Returns the reputation data for a creator
    /// @param creator The address of creator
    function profileScore(address creator) external view returns (uint256) {
        return reputation.getScore(creator);
    }

    /// @notice Returns the tier for a creator
    /// @param creator The address of creator
    function profileTier(address creator) external view returns (string memory) {
        return reputation.getTier(creator);
    }
}