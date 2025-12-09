// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    // Tier thresholds (Bronze: 0-999, Silver: 1000-4999, Gold: 5000+)
    enum Tier { None, Bronze, Silver, Gold }
    mapping(uint256 => Tier) private _tokenIdToTier;
    mapping(uint256 => uint256) private _tokenIdToScore;

    // Events
    event InfluenceUpdated(uint256 tokenId, address creator, uint256 newScore, string tier);
    event TierUpgraded(uint256 tokenId, address creator, string newTier);

    constructor() ERC721("InfluencerNFT", "INFT") Ownable(msg.sender) {}

    function mintNFT(
        address to,
        string memory tokenURI,
        string memory creatorName,
        string memory category
    ) public onlyOwner returns (uint256) {
        uint256 tokenId = _tokenIdCounter.current();
        _tokenIdCounter.increment();
        _mint(to, tokenId);
        _setTokenURI(tokenId, tokenURI);
        _tokenIdToScore[tokenId] = 0; // Initialize score
        emit InfluenceUpdated(tokenId, to, 0, "None");
        return tokenId;
    }

    function updateScore(uint256 tokenId, uint256 points) external {
        require(ownerOf(tokenId) == msg.sender || msg.sender == owner(), "Not owner or admin");
        uint256 newScore = _tokenIdToScore[tokenId] + points;
        _tokenIdToScore[tokenId] = newScore;

        Tier newTier = _computeTier(newScore);
        _tokenIdToTier[tokenId] = newTier;

        emit InfluenceUpdated(
            tokenId,
            ownerOf(tokenId),
            newScore,
            _tierToString(newTier)
        );

        if (newTier != _computeTier(newScore - points)) {
            emit TierUpgraded(
                tokenId,
                ownerOf(tokenId),
                _tierToString(newTier)
            );
        }
    }

    function getScore(uint256 tokenId) public view returns (uint256) {
        return _tokenIdToScore[tokenId];
    }

    function getTier(uint256 tokenId) public view returns (string memory) {
        return _tierToString(_tokenIdToTier[tokenId]);
    }

    function _computeTier(uint256 score) private pure returns (Tier) {
        if (score >= 5000) return Tier.Gold;
        if (score >= 1000) return Tier.Silver;
        if (score > 0) return Tier.Bronze;
        return Tier.None;
    }

    function _tierToString(Tier tier) private pure returns (string memory) {
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        if (tier == Tier.Bronze) return "Bronze";
        return "None";
    }
}