// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    uint256 private _nextTokenId;

    enum Category {
        Gaming,
        Art,
        Music,
        Education,
        Lifestyle,
        Technology,
        Other
    }

    struct CreatorProfile {
        string name;
        Category category;
        uint256 registrationTime;
        bool exists;
    }

    mapping(address => CreatorProfile) public creatorProfiles;
    mapping(address => uint256) public creatorToTokenId;
    mapping(uint256 => address) public tokenIdToCreator;
    address public reputationManager;

    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        Category category
    );
    event CreatorProfileUpdated(
        address indexed creator,
        string newName,
        Category newCategory
    );
    event MetadataUpdated(address indexed creator, uint256 tokenId, string uri);

    modifier onlyReputationManager() {
        require(
            msg.sender == reputationManager,
            "Only ReputationManager can call"
        );
        _;
    }

    constructor() ERC721("InfluencerNFT", "INFT") Ownable(msg.sender) {
        _nextTokenId = 1;
    }

    function setReputationManager(address _reputationManager) external onlyOwner {
        require(_reputationManager != address(0), "Invalid address");
        reputationManager = _reputationManager;
    }

    function registerCreator(
        string memory name,
        Category category,
        string memory metadataURI
    ) external {
        require(!creatorProfiles[msg.sender].exists, "Creator already exists");
        require(bytes(name).length > 0, "Name cannot be empty");

        uint256 tokenId = _nextTokenId++;

        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataURI);

        creatorProfiles[msg.sender] = CreatorProfile({
            name: name,
            category: category,
            registrationTime: block.timestamp,
            exists: true
        });

        creatorToTokenId[msg.sender] = tokenId;
        tokenIdToCreator[tokenId] = msg.sender;

        emit CreatorRegistered(msg.sender, tokenId, name, category);
    }

    function updateProfile(string memory newName, Category newCategory) external {
        require(creatorProfiles[msg.sender].exists, "Creator does not exist");
        require(bytes(newName).length > 0, "Name cannot be empty");

        creatorProfiles[msg.sender].name = newName;
        creatorProfiles[msg.sender].category = newCategory;

        emit CreatorProfileUpdated(msg.sender, newName, newCategory);
    }

    function updateMetadataURI(string memory newURI) external {
        require(creatorProfiles[msg.sender].exists, "Creator does not exist");
        uint256 tokenId = creatorToTokenId[msg.sender];

        _setTokenURI(tokenId, newURI);
        emit MetadataUpdated(msg.sender, tokenId, newURI);
    }

    function getCreatorProfile(address creator)
        external
        view
        returns (string memory name, Category category, uint256 registrationTime)
    {
        require(creatorProfiles[creator].exists, "Creator does not exist");
        CreatorProfile memory profile = creatorProfiles[creator];
        return (profile.name, profile.category, profile.registrationTime);
    }

    function isCreator(address creator) external view returns (bool) {
        return creatorProfiles[creator].exists;
    }

    // Soulbound: prevent transfers
    function _update(address to, uint256 tokenId, address auth)
        internal
        virtual
        override
        returns (address)
    {
        address from = _ownerOf(tokenId);
        if (from != address(0) && to != address(0)) {
            revert("InfluencerNFT: transfers are disabled (soulbound)");
        }
        return super._update(to, tokenId, auth);
    }

    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
