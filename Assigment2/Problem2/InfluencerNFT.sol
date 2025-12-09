// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

contract InfluencerNFT is ERC721, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    enum Tier {
        Bronze,
        Silver,
        Gold
    }

    struct CreatorProfile {
        string name;
        string category;
        string avatarURI;
        Tier tier;
        bool exists;
    }

    mapping(uint256 => CreatorProfile) private _profiles;
    mapping(address => uint256) public creatorToken;

    address public reputationManager;

    event CreatorMinted(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string avatarURI
    );

    event TierUpdated(
        uint256 indexed tokenId,
        Tier oldTier,
        Tier newTier
    );

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Caller not ReputationManager");
        _;
    }

    constructor()
        ERC721("InfluencerProfile", "INFP")
        Ownable(msg.sender)   // ⭐ OpenZeppelin v5 requires this
    {}

    function setReputationManager(address manager) external onlyOwner {
        require(manager != address(0), "Invalid manager address");
        reputationManager = manager;
    }

    function mintCreatorProfile(
        string memory name,
        string memory category,
        string memory avatarURI
    ) external returns (uint256) {

        require(creatorToken[msg.sender] == 0, "Creator already has NFT");

        _tokenIdCounter.increment();
        uint256 tokenId = _tokenIdCounter.current();

        _safeMint(msg.sender, tokenId);

        _profiles[tokenId] = CreatorProfile({
            name: name,
            category: category,
            avatarURI: avatarURI,
            tier: Tier.Bronze,
            exists: true
        });

        creatorToken[msg.sender] = tokenId;

        emit CreatorMinted(msg.sender, tokenId, name, category, avatarURI);
        return tokenId;
    }

    function getCreatorProfile(uint256 tokenId)
        external
        view
        returns (
            string memory name,
            string memory category,
            string memory avatarURI,
            Tier tier
        )
    {
        require(_profiles[tokenId].exists, "Profile not found");
        CreatorProfile memory p = _profiles[tokenId];
        return (p.name, p.category, p.avatarURI, p.tier);
    }

    function updateTier(uint256 tokenId, uint8 newTier)
        external
        onlyReputationManager
    {
        require(_profiles[tokenId].exists, "Profile not found");
        require(newTier <= uint8(Tier.Gold), "Invalid tier");

        Tier oldTier = _profiles[tokenId].tier;
        Tier newTierEnum = Tier(newTier);

        if (oldTier != newTierEnum) {
            _profiles[tokenId].tier = newTierEnum;
            emit TierUpdated(tokenId, oldTier, newTierEnum);
        }
    }
}
