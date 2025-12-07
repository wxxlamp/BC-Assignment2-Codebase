// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    uint256 private _nextTokenId = 1;

    // Address of the ReputationManager contract that is allowed to mint
    address public reputationManager;

    struct CreatorProfile {
        string name;
        string category;
        address creator;
    }

    // tokenId => profile
    mapping(uint256 => CreatorProfile) public profiles;
    // creator address => tokenId
    mapping(address => uint256) public profileTokenOf;

    event ReputationManagerUpdated(address indexed newManager);
    event CreatorProfileMinted(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string metadataURI
    );

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Not reputation manager");
        _;
    }

    constructor() 
        ERC721("Influencer Profile NFT", "INF")
        Ownable(msg.sender)  // ✅ REQUIRED FOR OpenZeppelin Ownable v5.x
    {}

    function setReputationManager(address _manager) external onlyOwner {
        reputationManager = _manager;
        emit ReputationManagerUpdated(_manager);
    }

    /// @notice Mint a profile NFT for a creator (called only by ReputationManager)
    function mintProfileNFT(
        address creator,
        string calldata name,
        string calldata category,
        string calldata metadataURI
    ) external onlyReputationManager returns (uint256) {
        require(creator != address(0), "Zero creator");
        require(profileTokenOf[creator] == 0, "Profile exists");

        uint256 tokenId = _nextTokenId++;
        _safeMint(creator, tokenId);
        _setTokenURI(tokenId, metadataURI);

        profiles[tokenId] = CreatorProfile({
            name: name,
            category: category,
            creator: creator
        });

        profileTokenOf[creator] = tokenId;

        emit CreatorProfileMinted(creator, tokenId, name, category, metadataURI);

        return tokenId;
    }

    function getProfileByCreator(address creator)
        external
        view
        returns (
            uint256 tokenId,
            string memory name,
            string memory category,
            string memory uri
        )
    {
        tokenId = profileTokenOf[creator];
        require(tokenId != 0, "No profile");

        CreatorProfile memory p = profiles[tokenId];
        name = p.name;
        category = p.category;
        uri = tokenURI(tokenId);
    }
}