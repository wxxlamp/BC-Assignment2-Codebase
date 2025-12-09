// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title InfluencerNFT
 * @dev ERC-721 contract for creator profiles and reputation tiers.
 *
 * Features (matches assignment spec):
 * - Creator registration and NFT minting (one profile NFT per creator).
 * - Stores creator name, category and avatar metadata URI.
 * - Stores current influence tier ("Bronze", "Silver", "Gold").
 * - Tier can only be updated by the ReputationManager contract.
 *
 * This contract is designed to be used together with ReputationManager.sol.
 */

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    /// @dev Incremental token id counter (starts from 1).
    uint256 private _nextTokenId = 1;

    /// @dev Address of the ReputationManager contract allowed to update tiers.
    address public reputationManager;

    /**
     * @dev Creator profile stored on-chain.
     * - name: creator display name
     * - category: content category (e.g., Music, Gaming)
     * - avatarURI: URI pointing to avatar / profile metadata (e.g., IPFS)
     * - tier: current influence tier, e.g., "Bronze", "Silver", "Gold"
     * - wallet: creator wallet address
     */
    struct CreatorProfile {
        string name;
        string category;
        string avatarURI;
        string tier;
        address wallet;
    }

    /// @dev Mapping from token id to creator profile.
    mapping(uint256 => CreatorProfile) public creatorProfiles;

    /// @dev Mapping from creator wallet to token id (enforces 1 profile per creator).
    mapping(address => uint256) public creatorTokenId;

    /// @dev Emitted when a new creator profile NFT is registered and minted.
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId);

    /// @dev Emitted when a creator tier is updated by the ReputationManager.
    event TierUpdated(address indexed creator, string newTier);

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Only ReputationManager");
        _;
    }

    constructor(string memory name_, string memory symbol_)
    ERC721(name_, symbol_)
    Ownable(msg.sender)
    {}


    /**
     * @notice Set the ReputationManager contract address.
     * @dev Only owner can call this once per deployment or when upgrading manager.
     * @param _reputationManager Address of the ReputationManager contract.
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        require(_reputationManager != address(0), "Invalid manager address");
        reputationManager = _reputationManager;
    }

    /**
     * @notice Register a new creator and mint a profile NFT.
     * @dev One NFT per creator wallet is enforced.
     *
     * @param creatorName  Human-readable creator name.
     * @param category     Creator category (e.g., "Music", "Gaming").
     * @param avatarURI    URI to avatar / metadata (e.g., IPFS JSON).
     * @param tokenURI_    ERC-721 tokenURI for this profile NFT.
     */
    function registerCreator(
        string calldata creatorName,
        string calldata category,
        string calldata avatarURI,
        string calldata tokenURI_
    ) external {
        require(creatorTokenId[msg.sender] == 0, "Creator already registered");

        uint256 tokenId = _nextTokenId;
        _nextTokenId += 1;

        // Mint profile NFT to the creator.
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI_);

        // Initialize creator profile with default "Bronze" tier.
        creatorProfiles[tokenId] = CreatorProfile({
            name: creatorName,
            category: category,
            avatarURI: avatarURI,
            tier: "Bronze",
            wallet: msg.sender
        });

        creatorTokenId[msg.sender] = tokenId;

        emit CreatorRegistered(msg.sender, tokenId);
    }

    /**
     * @notice Update the tier of a creator profile.
     * @dev Can only be called by the ReputationManager contract.
     *
     * @param creator  Creator wallet address.
     * @param newTier  New tier string ("Bronze", "Silver", "Gold", etc.).
     */
    function updateTier(address creator, string calldata newTier) external onlyReputationManager {
        uint256 tokenId = creatorTokenId[creator];
        require(tokenId != 0, "Creator not registered");

        creatorProfiles[tokenId].tier = newTier;

        emit TierUpdated(creator, newTier);
    }

    /**
     * @notice Get profile information for a creator by address.
     * @param creator Creator wallet address.
     * @return profile CreatorProfile struct.
     * @return tokenId Associated NFT token id.
     */
    function getCreatorProfile(address creator)
        external
        view
        returns (CreatorProfile memory profile, uint256 tokenId)
    {
        tokenId = creatorTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        profile = creatorProfiles[tokenId];
    }
}
