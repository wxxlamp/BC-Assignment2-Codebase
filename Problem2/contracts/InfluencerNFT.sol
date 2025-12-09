// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721, Ownable {
    uint256 public nextTokenId;

    struct CreatorProfile {
        string name;
        string category;
        string avatarURI;
    }

    mapping(address => CreatorProfile) public creatorProfiles;
    mapping(address => uint256) public influenceScores;
    mapping(address => string) public tiers;

    event CreatorRegistered(address indexed creator, uint256 tokenId);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string newTier);

    constructor() ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {}

    function registerCreator(string memory name, string memory category, string memory avatarURI) external {
        require(balanceOf(msg.sender) == 0, "Already registered");

        creatorProfiles[msg.sender] = CreatorProfile(name, category, avatarURI);
        _safeMint(msg.sender, nextTokenId);

        emit CreatorRegistered(msg.sender, nextTokenId);
        nextTokenId++;
    }

    function _updateTier(address creator) internal returns (string memory) {
        uint256 score = influenceScores[creator];
        string memory tier;

        if (score >= 1000) tier = "Gold";
        else if (score >= 500) tier = "Silver";
        else tier = "Bronze";

        tiers[creator] = tier;
        return tier;
    }

    function updateInfluence(address creator, uint256 newScore) external onlyOwner {
        influenceScores[creator] = newScore;
        string memory tier = _updateTier(creator);
        emit InfluenceUpdated(creator, newScore, tier);
    }
}
