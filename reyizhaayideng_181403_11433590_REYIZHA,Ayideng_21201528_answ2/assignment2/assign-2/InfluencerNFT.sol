// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    using Strings for uint256;
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    enum Tier { None, Bronze, Silver, Gold, Platinum }

    struct CreatorProfile {
        string name;
        string category;
        uint256 influenceScore;
        Tier currentTier;
        uint256 lastUpdated;
    }

    mapping(address => CreatorProfile) private _creatorProfiles;
    mapping(address => bool) private _registeredCreators;

    event CreatorRegistered(address indexed creator, uint256 tokenId, string name);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierUpgraded(address indexed creator, string oldTier, string newTier);

    // 修复：为 Ownable 传递 initialOwner 参数
    constructor() ERC721("CreatorIdentity", "CID") Ownable(msg.sender) {}

    function registerCreator(
        string memory name,
        string memory category,
        string memory tokenURI
    ) external returns (uint256) {
        require(!_registeredCreators[msg.sender], "Already registered");

        _tokenIdCounter.increment();
        uint256 tokenId = _tokenIdCounter.current();
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI);

        _creatorProfiles[msg.sender] = CreatorProfile({
            name: name,
            category: category,
            influenceScore: 0,
            currentTier: Tier.None,
            lastUpdated: block.timestamp
        });

        _registeredCreators[msg.sender] = true;
        emit CreatorRegistered(msg.sender, tokenId, name);
        return tokenId;
    }

    function updateInfluenceScore(address creator, uint256 points) external {
        require(_registeredCreators[creator], "Not a registered creator");

        CreatorProfile storage profile = _creatorProfiles[creator];
        profile.influenceScore += points;
        profile.lastUpdated = block.timestamp;

        Tier newTier = _calculateTier(profile.influenceScore);
        if (newTier != profile.currentTier) {
            emit TierUpgraded(
                creator,
                _tierToString(profile.currentTier),
                _tierToString(newTier)
            );
            profile.currentTier = newTier;
        }

        emit InfluenceUpdated(
            creator,
            profile.influenceScore,
            _tierToString(profile.currentTier)
        );
    }

    function getCreatorProfile(address creator)
        external
        view
        returns (CreatorProfile memory)
    {
        require(_registeredCreators[creator], "Not a registered creator");
        return _creatorProfiles[creator];
    }

    function _calculateTier(uint256 score) private view returns (Tier) {
        if (score >= 10000) return Tier.Platinum;
        if (score >= 5000) return Tier.Gold;
        if (score >= 1000) return Tier.Silver;
        if (score > 0) return Tier.Bronze;
        return Tier.None;
    }

    function _tierToString(Tier tier) private pure returns (string memory) {
        if (tier == Tier.Platinum) return "Platinum";
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        if (tier == Tier.Bronze) return "Bronze";
        return "None";
    }

    // 解决接口冲突
    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    // 解决 tokenURI 冲突
    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }
}