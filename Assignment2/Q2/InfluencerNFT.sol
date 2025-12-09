// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

interface IReputationManager {
    function initializeReputationRecord(address creator) external;
}

/// @title NFT-Based Influencer Profile
/// @notice Each creator can own exactly one profile NFT. This NFT stores:
///         - basic creator metadata (name, category, avatar URI)
///         - the current influence score
///         - the current influence tier (Bronze / Silver / Gold)
///         All influence-related data is updated only through the ReputationManager contract.
contract InfluencerNFT is ERC721, Ownable(msg.sender) {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds; // Counter for incremental tokenId assignment

    /// @notice Address of the ReputationManager contract.
    ///         Only this contract is authorized to update score & tier for creators.
    IReputationManager public reputationManager;

    /// @notice On-chain profile information associated with each creator.
    /// @dev Stored in a mapping using tokenId as the key.
    struct CreatorProfile {
        string name;        // Creator's display name
        string category;    // Content category, e.g., "Art", "Gaming", "Music"
        string avatarURI;   // IPFS/HTTPS URL for profile avatar image
        uint256 score;      // Influence score, managed by ReputationManager
        string tier;        // Current influence tier label
        bool registered;    // Whether this creator has successfully registered
    }

    // tokenId → CreatorProfile
    mapping(uint256 => CreatorProfile) private _profiles;

    // Address → tokenId (each address can only register once)
    mapping(address => uint256) public creatorTokenId;

    // Emitted when the ReputationManager contract is set
    event ReputationManagerSet(address indexed manager);

    /// @notice Emitted when a creator registers and mints their profile NFT.
    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string avatarURI
    );

    /// @notice Emitted whenever a creator's influence score or tier is updated.
    event InfluenceUpdated(
        address indexed creator,
        uint256 indexed tokenId,
        uint256 newScore,
        string newTier
    );

    constructor() ERC721("InfluencerProfile", "INF") {}

    // ------------------------------------------------------------------------
    // Admin Configuration
    // ------------------------------------------------------------------------

    /// @notice Set the ReputationManager contract address.
    /// @dev Only the contract owner can set/update this address.
    function setReputationManager(address manager) external onlyOwner {
        require(manager != address(0), "Invalid manager");
        reputationManager = IReputationManager(manager);
        emit ReputationManagerSet(manager);
    }

    /// @dev Restricts function execution to the ReputationManager only.
    modifier onlyReputationManager() {
        require(msg.sender == address(reputationManager), "Not reputation manager");
        _;
    }

    // ------------------------------------------------------------------------
    // Creator Registration & Query
    // ------------------------------------------------------------------------

    /// @notice Called by a creator to mint their profile NFT.
    /// @dev Each address can only mint one profile NFT.
    /// @param name_      Display name of the creator
    /// @param category_  Category of content created by the user
    /// @param avatarURI_ URI to an avatar image (IPFS recommended)
    /// @return tokenId   The ID of the newly minted profile NFT
    function registerCreator(
        string calldata name_,
        string calldata category_,
        string calldata avatarURI_
    ) external returns (uint256) {
        require(creatorTokenId[msg.sender] == 0, "Already registered");

        _tokenIds.increment();
        uint256 newId = _tokenIds.current();

        // Mint the profile NFT to the creator's address
        _safeMint(msg.sender, newId);

        // Store creator metadata and initialize score/tier
        _profiles[newId] = CreatorProfile({
            name: name_,
            category: category_,
            avatarURI: avatarURI_,
            score: 0,
            tier: "Bronze",   // Default tier for new creators
            registered: true
        });

        // Sync information to ReputationManager
        IReputationManager(reputationManager).initializeReputationRecord(msg.sender);

        // Record mapping from address → tokenId
        creatorTokenId[msg.sender] = newId;

        emit CreatorRegistered(msg.sender, newId, name_, category_, avatarURI_);
        return newId;
    }

    /// @notice Fetch the full profile struct associated with a given tokenId.
    /// @dev Uses try/catch on ownerOf for existence check (ERC721 v5 does not expose _exists()).
    function getProfileByToken(uint256 tokenId)
        external
        view
        returns (CreatorProfile memory)
    {
        // Validate that the token exists
        try this.ownerOf(tokenId) returns (address) {
            // token exists
        } catch {
            revert("Nonexistent token");
        }
        return _profiles[tokenId];
    }

    /// @notice Fetch a creator's profile using their wallet address.
    /// @dev Fails if the creator has not registered a profile NFT.
    function getProfileByCreator(address creator)
        external
        view
        returns (CreatorProfile memory)
    {
        uint256 tokenId = creatorTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        return _profiles[tokenId];
    }

    // ------------------------------------------------------------------------
    // Influence Update Interface (Restricted to ReputationManager)
    // ------------------------------------------------------------------------

    /// @notice ReputationManager calls this to update score & tier on the NFT.
    /// @dev Only the ReputationManager address is authorized.
    /// @param creator   The creator whose reputation is being updated
    /// @param newScore  Updated influence score
    /// @param newTier   Updated tier label ("Bronze", "Silver", or "Gold")
    function updateInfluence(
        address creator,
        uint256 newScore,
        string calldata newTier
    ) external onlyReputationManager {
        uint256 tokenId = creatorTokenId[creator];

        // Validate that the creator has a registered NFT
        require(
            tokenId != 0 && _ownerOf(tokenId) != address(0),
            "Creator not registered"
        );

        // Modify the stored profile data
        CreatorProfile storage profile = _profiles[tokenId];
        profile.score = newScore;
        profile.tier = newTier;

        emit InfluenceUpdated(creator, tokenId, newScore, newTier);
    }
}
