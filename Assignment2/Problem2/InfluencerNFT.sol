// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title Influencer Profile NFT (ERC-721)
/// @notice One profile NFT per creator, storing basic metadata and
///         recording influence score + tier. Score/tier are updated
///         by the ReputationManager contract only.
contract InfluencerNFT is ERC721, Ownable {
    /// @dev Influence tiers based on score thresholds.
    enum Tier {
        None,
        Bronze,
        Silver,
        Gold
    }

    /// @dev Per-creator profile data.
    struct CreatorProfile {
        string name;        // creator display name
        string category;    // e.g. Gaming, Music, Education
        string avatarURI;   // tokenURI (IPFS or HTTPS link to metadata JSON)
        uint256 score;      // current influence score
        Tier tier;          // current influence tier
    }

    // Autoincrementing token id
    uint256 private _nextTokenId = 1;

    // tokenId => profile
    mapping(uint256 => CreatorProfile) private _profiles;

    // each address can have at most one profile NFT
    mapping(address => uint256) public creatorToTokenId;

    // Reputation manager that is allowed to update scores/tier
    address public reputationManager;

    /// @notice Emitted when a creator mints their profile NFT.
    event InfluencerRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string avatarURI
    );

    /// @notice Emitted whenever a creator's influence score changes.
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier
    );

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Not reputation manager");
        _;
    }

    /// @dev Constructor: also passes msg.sender to Ownable (OZ v5).
    constructor()
        ERC721("InfluencerProfile", "INFL")
        Ownable(msg.sender)
    {}

    /// @notice Set the reputation manager contract (one-time setup by owner).
    function setReputationManager(address _manager) external onlyOwner {
        require(_manager != address(0), "Zero address");
        reputationManager = _manager;
    }

    /// @notice Register msg.sender as a creator and mint a profile NFT.
    /// @param name      Creator display name.
    /// @param category  Creator category (e.g., "Gaming").
    /// @param avatarURI IPFS/HTTP URI to metadata JSON for this profile.
    function registerCreator(
        string calldata name,
        string calldata category,
        string calldata avatarURI
    ) external returns (uint256 tokenId) {
        require(creatorToTokenId[msg.sender] == 0, "Creator already registered");

        tokenId = _nextTokenId++;
        _safeMint(msg.sender, tokenId);

        _profiles[tokenId] = CreatorProfile({
            name: name,
            category: category,
            avatarURI: avatarURI,
            score: 0,
            tier: Tier.None
        });

        creatorToTokenId[msg.sender] = tokenId;

        emit InfluencerRegistered(msg.sender, tokenId, name, category, avatarURI);
    }

    /// @notice View full profile data for a given token.
    function getProfile(uint256 tokenId)
        external
        view
        returns (CreatorProfile memory)
    {
        // OZ v5 replacement for _exists
        _requireOwned(tokenId);
        return _profiles[tokenId];
    }

    /// @notice tokenURI is stored per-profile as avatarURI (metadata JSON URI).
    function tokenURI(uint256 tokenId)
        public
        view
        override
        returns (string memory)
    {
        _requireOwned(tokenId); // reverts if token doesn't exist
        return _profiles[tokenId].avatarURI;
    }

    /// @notice Called by the ReputationManager whenever a score changes.
    function updateInfluence(address creator, uint256 newScore)
        external
        onlyReputationManager
    {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not registered");

        CreatorProfile storage profile = _profiles[tokenId];
        profile.score = newScore;

        Tier newTier = _calculateTier(newScore);
        profile.tier = newTier;

        emit InfluenceUpdated(creator, newScore, _tierToString(newTier));
    }

    /// @dev Tier thresholds – adjust as you like.
    ///      0       : None
    ///      1–299   : Bronze
    ///      300–999 : Silver
    ///      >= 1000 : Gold
    function _calculateTier(uint256 score) internal pure returns (Tier) {
        if (score >= 1000) {
            return Tier.Gold;
        } else if (score >= 300) {
            return Tier.Silver;
        } else if (score > 0) {
            return Tier.Bronze;
        } else {
            return Tier.None;
        }
    }

    function _tierToString(Tier tier) internal pure returns (string memory) {
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        if (tier == Tier.Bronze) return "Bronze";
        return "None";
    }
}
