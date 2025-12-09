// SPDX-License-Identifier: MIT
// Compatible with OpenZeppelin Contracts ^5.4.0
pragma solidity ^0.8.27;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

interface IReputationManager {
    function scoreOf(address creator) external view returns (uint256);
    function tierOf(address creator) external view returns (string memory);
}

contract InfluencerNFT is ERC721, Ownable {
    struct Profile {
        string name;
        string category;
        string avatarURI; // IPFS or HTTPS metadata URI
    }

    // creator address -> tokenId
    mapping(address => uint256) public creatorTokenId;
    // tokenId -> profile metadata
    mapping(uint256 => Profile) public profiles;

    // External reputation source (upgradable via owner)
    IReputationManager public reputation;

    // Incremental token IDs
    uint256 private _nextId = 1;

    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string avatarURI
    );
    event AvatarUpdated(uint256 indexed tokenId, string newAvatarURI);

    constructor(address initialOwner, address reputationManager)
        ERC721("InfluencerNFT", "INFL")
        Ownable(initialOwner)
    {
        reputation = IReputationManager(reputationManager);
    }

    function setReputationManager(address reputationManager) external onlyOwner {
        reputation = IReputationManager(reputationManager);
    }

    // One profile NFT per creator (prevents duplicates)
    function mintProfile(
        string calldata name,
        string calldata category,
        string calldata avatarURI
    ) external {
        require(creatorTokenId[msg.sender] == 0, "Profile already exists");
        uint256 tokenId = _nextId++;
        creatorTokenId[msg.sender] = tokenId;
        profiles[tokenId] = Profile({
            name: name,
            category: category,
            avatarURI: avatarURI
        });
        _safeMint(msg.sender, tokenId);
        emit CreatorRegistered(msg.sender, tokenId, name, category, avatarURI);
    }

    function updateAvatarURI(string calldata newAvatarURI) external {
        uint256 tokenId = creatorTokenId[msg.sender];
        require(tokenId != 0, "No profile");
        profiles[tokenId].avatarURI = newAvatarURI;
        emit AvatarUpdated(tokenId, newAvatarURI);
    }

    // View helpers bridging on-chain reputation
    function influenceScore(address creator) external view returns (uint256) {
        return reputation.scoreOf(creator);
    }

    function influenceTier(address creator)
        external
        view
        returns (string memory)
    {
        return reputation.tierOf(creator);
    }

    // Token URI pattern (metadata stored off-chain)
    function tokenURI(uint256 tokenId)
        public
        view
        override
        returns (string memory)
    {
        require(_ownerOf(tokenId) != address(0), "Nonexistent token");
        // For demo: return avatarURI directly; in production, serve a JSON metadata URI
        return profiles[tokenId].avatarURI;
    }
}
