// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

import "./ReputationManager.sol";

/**
 * @title InfluencerNFT
 * Each creator mints ONE profile NFT with metadata URI.
 * Tier is read from ReputationManager.
 */
contract InfluencerNFT is ERC721URIStorage, Ownable {
    struct Profile {
        string name;
        string category;
        string avatarURI;
    }

    // tokenId counter (start from 1)
    uint256 private nextTokenId = 1;

    mapping(address => uint256) public tokenOfCreator;
    mapping(uint256 => Profile) public profileOfToken;

    ReputationManager public reputation;

    event CreatorRegistered(
        address indexed creator,
        uint256 tokenId,
        string name,
        string category,
        string avatarURI
    );

    constructor(address reputationAddr)
        ERC721("Influencer Profile", "INFL")
        Ownable(msg.sender)
    {
        require(reputationAddr != address(0), "zero reputation");
        reputation = ReputationManager(reputationAddr);
    }

    function registerCreator(
        string calldata creatorName,
        string calldata category,
        string calldata avatarURI,
        string calldata tokenURI_
    ) external {
        require(tokenOfCreator[msg.sender] == 0, "already registered");

        uint256 newId = nextTokenId;
        nextTokenId += 1;

        _mint(msg.sender, newId);
        _setTokenURI(newId, tokenURI_);

        tokenOfCreator[msg.sender] = newId;
        profileOfToken[newId] = Profile({
            name: creatorName,
            category: category,
            avatarURI: avatarURI
        });

        emit CreatorRegistered(msg.sender, newId, creatorName, category, avatarURI);
    }

    function getProfile(address creator)
        external
        view
        returns (Profile memory, uint256 tokenId)
    {
        uint256 id = tokenOfCreator[creator];
        require(id != 0, "not registered");
        return (profileOfToken[id], id);
    }

    function getTier(address creator)
        external
        view
        returns (ReputationManager.Tier)
    {
        return reputation.tierOf(creator);
    }

    function getScore(address creator) external view returns (uint256) {
        return reputation.scoreOf(creator);
    }
}
