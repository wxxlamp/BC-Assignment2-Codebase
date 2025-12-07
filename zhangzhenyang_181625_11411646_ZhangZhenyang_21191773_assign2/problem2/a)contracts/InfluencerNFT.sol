// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

contract InfluencerNFT is ERC721URIStorage, AccessControl {
    bytes32 public constant UPDATER_ROLE = keccak256("UPDATER_ROLE");

    enum Tier { Bronze, Silver, Gold }

    struct CreatorProfile {
        string name;
        string category;
        uint256 score;
        Tier tier;
    }

    uint256 private _nextTokenId;
    mapping(uint256 => CreatorProfile) public profiles;
    mapping(address => uint256) public creatorToTokenId;
    mapping(address => bool) public hasProfile;

    event CreatorRegistered(address indexed creator, uint256 tokenId, string name);
    event InfluenceUpdated(address indexed creator, uint256 tokenId, uint256 newScore, string tier);
    event TierChanged(address indexed creator, uint256 tokenId, string oldTier, string newTier);

    constructor() ERC721("InfluencerIdentity", "INFL") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _nextTokenId = 1;
    }

    function registerCreator(string memory name, string memory category, string memory uri) external {
        require(!hasProfile[msg.sender], "Creator already has a profile");
        
        uint256 tokenId = _nextTokenId++;
        _mint(msg.sender, tokenId);
        _setTokenURI(tokenId, uri);

        profiles[tokenId] = CreatorProfile({
            name: name,
            category: category,
            score: 0,
            tier: Tier.Bronze
        });

        creatorToTokenId[msg.sender] = tokenId;
        hasProfile[msg.sender] = true;

        emit CreatorRegistered(msg.sender, tokenId, name);
    }

    function updateScore(address creator, uint256 points) external onlyRole(UPDATER_ROLE) {
        require(hasProfile[creator], "Creator not registered");
        uint256 tokenId = creatorToTokenId[creator];
        CreatorProfile storage profile = profiles[tokenId];

        Tier oldTier = profile.tier;
        profile.score += points;
        profile.tier = _calculateTier(profile.score);

        emit InfluenceUpdated(creator, tokenId, profile.score, _tierToString(profile.tier));

        if (oldTier != profile.tier) {
            emit TierChanged(creator, tokenId, _tierToString(oldTier), _tierToString(profile.tier));
        }
    }

    function _calculateTier(uint256 score) internal pure returns (Tier) {
        if (score >= 500) {
            return Tier.Gold;
        } else if (score >= 100) {
            return Tier.Silver;
        } else {
            return Tier.Bronze;
        }
    }

    function _tierToString(Tier tier) internal pure returns (string memory) {
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        return "Bronze";
    }

    function getProfile(address creator) external view returns (CreatorProfile memory) {
        require(hasProfile[creator], "Creator not registered");
        return profiles[creatorToTokenId[creator]];
    }

    // Override supportsInterface to resolve conflict
    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC721URIStorage, AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
