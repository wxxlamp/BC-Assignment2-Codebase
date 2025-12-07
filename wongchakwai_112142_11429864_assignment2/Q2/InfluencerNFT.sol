// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import {Tier, ReputationManager} from "./ReputationManager.sol";

/**
 * @title InfluencerNFT
 * @dev ERC-721 profile NFTs for creators. Each creator can mint one profile NFT
 * that stores off-chain metadata (IPFS URI) and links to the ReputationManager
 * for dynamic tier queries.
 */
contract InfluencerNFT is ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds;

    struct Profile {
        string creatorName;
        string category;
        string avatarURI; // off-chain image/metadata pointer
    }

    mapping(uint256 => Profile) public profiles;

    ReputationManager public reputationManager;

    event ProfileMinted(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string avatarURI
    );

    constructor(
        address _reputationManager
    ) ERC721("InfluencerProfile", "INFLU") Ownable(msg.sender) {
        reputationManager = ReputationManager(_reputationManager);
    }

    /**
     * @dev Mint a profile NFT. Creator mints to their own address and provides metadata URI.
     */
    function mintProfile(
        string calldata creatorName,
        string calldata category,
        string calldata avatarURI,
        string calldata tokenURI
    ) external returns (uint256) {
        _tokenIds.increment();
        uint256 newId = _tokenIds.current();
        _safeMint(msg.sender, newId);
        _setTokenURI(newId, tokenURI);
        profiles[newId] = Profile({
            creatorName: creatorName,
            category: category,
            avatarURI: avatarURI
        });
        emit ProfileMinted(msg.sender, newId, creatorName, category, avatarURI);
        return newId;
    }

    /**
     * @dev Returns the tier for the owner of the given tokenId by querying the ReputationManager.
     */
    function tierOfToken(uint256 tokenId) public view returns (Tier) {
        address ownerAddr = ownerOf(tokenId);
        return reputationManager.tierOf(ownerAddr);
    }

    /**
     * @dev Optional helper to get a human-readable tier name for a token owner.
     */
    function tierNameOfToken(
        uint256 tokenId
    ) external view returns (string memory) {
        Tier t = tierOfToken(tokenId);
        if (t == Tier.Gold) return "Gold";
        if (t == Tier.Silver) return "Silver";
        return "Bronze";
    }
}
