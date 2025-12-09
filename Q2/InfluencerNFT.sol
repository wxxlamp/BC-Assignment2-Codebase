// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title Influencer Profile NFT
/// @notice Each creator mints a single ERC721 that represents their on-chain profile.
contract InfluencerNFT is ERC721, Ownable {
    struct CreatorProfile {
        string name;        // Creator display name
        string category;    // e.g., "Music", "Gaming", "Art"
        string metadataURI; // IPFS JSON with avatar & extra info
    }

    uint256 private _nextTokenId = 1;

    // tokenId => profile
    mapping(uint256 => CreatorProfile) private _profiles;

    // creator address => tokenId (enforces 1 NFT per creator)
    mapping(address => uint256) public creatorTokenId;

    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string metadataURI
    );

    constructor() ERC721("Influencer Profile", "INFL") Ownable(msg.sender) {}

    /// @notice Register creator & mint profile NFT (one-time per address)
    function registerCreator(
        string calldata name,
        string calldata category,
        string calldata metadataURI
    ) external returns (uint256 tokenId) {
        require(bytes(name).length > 0, "Empty name");
        require(bytes(category).length > 0, "Empty category");
        require(bytes(metadataURI).length > 0, "Empty URI");
        require(creatorTokenId[msg.sender] == 0, "Creator already registered");

        tokenId = _nextTokenId++;
        _safeMint(msg.sender, tokenId);

        _profiles[tokenId] = CreatorProfile({
            name: name,
            category: category,
            metadataURI: metadataURI
        });

        creatorTokenId[msg.sender] = tokenId;

        emit CreatorRegistered(msg.sender, tokenId, name, category, metadataURI);
    }

    /// @notice Read full profile for a given tokenId
    function getProfile(uint256 tokenId)
        external
        view
        returns (CreatorProfile memory)
    {
        require(_exists(tokenId), "Nonexistent token");
        return _profiles[tokenId];
    }

    /// @dev Use metadataURI stored in profile as tokenURI
    function tokenURI(uint256 tokenId)
        public
        view
        override
        returns (string memory)
    {
        require(_exists(tokenId), "Nonexistent token");
        return _profiles[tokenId].metadataURI;
    }
}
