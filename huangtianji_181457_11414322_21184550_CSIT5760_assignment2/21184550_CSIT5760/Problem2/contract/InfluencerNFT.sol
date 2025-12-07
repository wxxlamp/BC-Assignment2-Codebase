// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title Creator profile NFT
/// @notice Each creator can mint exactly one profile NFT as their on-chain badge.
/// @dev Uses ERC721URIStorage for tokenURI and a custom struct for on-chain profile data.
contract CreatorNft is ERC721URIStorage, Ownable(msg.sender) {

    /// @notice Basic creator profile data stored on-chain.
    /// @dev `extra` is a flexible key-value store for optional fields (e.g. links, bio).
    struct CreatorData {
        string creatorName;   // display name
        string categoryTag;   // e.g. "music", "game", "tech"
        string avatarLink;    // avatar image URL or IPFS URI
        mapping(string => string) extra;  // arbitrary metadata fields
    }

    /// @notice Maps wallet address to profile tokenId (0 means no profile yet).
    mapping(address => uint256) public profileIdByUser;

    /// @dev Maps tokenId to CreatorData.
    ///      Not public because the struct contains a mapping, which cannot be auto-exposed.
    mapping(uint256 => CreatorData) private creatorInfoById;

    /// @notice Next tokenId to be assigned.
    uint256 public nextTokenId = 1;

    /// @notice Optional pointer to the reputation board contract.
    /// @dev This is only stored for off-chain reference; current logic does not call it.
    address public repBoard;

    /// @notice Emitted when a new creator profile NFT is minted.
    event CreatorSignedUp(
        address indexed creator,
        uint256 indexed tokenId,
        string creatorName,
        string categoryTag
    );

    /// @notice Emitted when the reputation board address is updated.
    event RepBoardChanged(address indexed newBoard);

    /// @notice Emitted when an extra key-value field is updated.
    event ExtraFieldUpdated(uint256 indexed tokenId, string key, string value);

    /// @dev Name and symbol are fixed for this collection.
    constructor() ERC721("CreatorProfileNft", "CPNFT") {}

    /// @notice Set the reputation board contract address.
    /// @dev Only the contract owner can call this.
    function setRepBoard(address newBoard) external onlyOwner {
        repBoard = newBoard;
        emit RepBoardChanged(newBoard);
    }

    /// @notice Register a new creator and mint a profile NFT.
    /// @dev Each address can only register once. tokenURI is stored via ERC721URIStorage.
    /// @param creatorName Display name for the creator.
    /// @param categoryTag Simple category label, e.g. "music".
    /// @param avatarLink URI for the avatar image (IPFS or HTTPS).
    /// @param metadataUri Full metadata URI (standard ERC-721 JSON, typically on IPFS).
    /// @return newId The newly assigned tokenId for the profile NFT.
    function registerCreator(
        string calldata creatorName,
        string calldata categoryTag,
        string calldata avatarLink,
        string calldata metadataUri
    ) external returns (uint256 newId) {
        require(profileIdByUser[msg.sender] == 0, "already have profile");

        newId = nextTokenId;
        nextTokenId++;

        // Mint profile NFT to the caller.
        _safeMint(msg.sender, newId);

        // Set off-chain metadata URI (JSON stored on IPFS or similar).
        _setTokenURI(newId, metadataUri);

        // Link wallet to profile tokenId.
        profileIdByUser[msg.sender] = newId;

        // Store base profile data on-chain.
        CreatorData storage cd = creatorInfoById[newId];
        cd.creatorName = creatorName;
        cd.categoryTag = categoryTag;
        cd.avatarLink = avatarLink;

        emit CreatorSignedUp(msg.sender, newId, creatorName, categoryTag);
    }

    // ----------------------------------------------------------------------
    // Extra key-value metadata
    // ----------------------------------------------------------------------

    /// @notice Set an extra metadata field for a profile.
    /// @dev Only the owner of the profile NFT can modify its extra fields.
    ///      Common use cases: social links, website, short bio, etc.
    /// @param tokenId Profile tokenId.
    /// @param key Metadata key (e.g. "twitter", "youtube", "website").
    /// @param value Metadata value.
    function setExtraField(
        uint256 tokenId,
        string calldata key,
        string calldata value
    ) external {
        require(ownerOf(tokenId) == msg.sender, "not profile owner");
        creatorInfoById[tokenId].extra[key] = value;
        emit ExtraFieldUpdated(tokenId, key, value);
    }

    /// @notice Read an extra metadata field.
    /// @param tokenId Profile tokenId.
    /// @param key Metadata key.
    /// @return value Stored value for this key (empty string if not set).
    function getExtraField(
        uint256 tokenId,
        string calldata key
    ) external view returns (string memory value) {
        return creatorInfoById[tokenId].extra[key];
    }

    // ----------------------------------------------------------------------
    // Base profile getters
    // ----------------------------------------------------------------------

    /// @notice Get the base profile data for a given tokenId.
    /// @dev This exposes only the fixed fields; extra fields are read via getExtraField().
    /// @param tokenId Profile tokenId.
    /// @return creatorName Display name.
    /// @return categoryTag Category label.
    /// @return avatarLink Avatar URI.
    function getCreatorBase(
        uint256 tokenId
    )
        external
        view
        returns (
            string memory creatorName,
            string memory categoryTag,
            string memory avatarLink
        )
    {
        CreatorData storage cd = creatorInfoById[tokenId];
        return (cd.creatorName, cd.categoryTag, cd.avatarLink);
    }
}
