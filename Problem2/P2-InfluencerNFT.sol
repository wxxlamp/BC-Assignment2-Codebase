// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

/// Interface to interact with ReputationManager
interface IReputationManager {
    function tierOf(address creator) external view returns (string memory);
    function scoreOf(address creator) external view returns (uint256);
}

contract InfluencerNFT is ERC721URIStorage, AccessControl {
    using Counters for Counters.Counter;

    /// Role identifier for accounts allowed to register creators
    bytes32 public constant REGISTRAR_ROLE = keccak256("REGISTRAR_ROLE");

    /// Profile metadata stored on-chain
    struct Profile {
        string name;
        string category;
        string avatarURI;
        uint256 createdAt;
    }

    Counters.Counter private _ids;
    IReputationManager public reputationManager;

    /// Mapping to enforce one NFT per creator address
    mapping(address => uint256) public creatorTokenId;
    /// Mapping from tokenId to profile metadata
    mapping(uint256 => Profile) public profiles;

    /// Events for registration and profile updates
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId, string name, string category, string avatarURI);
    event ProfileUpdated(uint256 indexed tokenId, string name, string category, string avatarURI);

    constructor(address reputationManager_) ERC721("Influencer Profile", "INFL") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(REGISTRAR_ROLE, msg.sender);
        reputationManager = IReputationManager(reputationManager_);
    }

    /**
     * Explicit override required to resolve multiple inheritance conflict
     * between ERC721URIStorage and AccessControl.
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        virtual
        override(ERC721URIStorage, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }

    /// Update the linked ReputationManager contract (admin only)
    function setReputationManager(address reputationManager_) external onlyRole(DEFAULT_ADMIN_ROLE) {
        reputationManager = IReputationManager(reputationManager_);
    }

    /**
     * Mint a new profile NFT for a creator.
     * - Only accounts with REGISTRAR_ROLE can call this.
     * - Each creator can mint only once.
     * - Stores profile metadata and sets tokenURI.
     */
    function mintProfile(
        address creator,
        string calldata name,
        string calldata category,
        string calldata avatarURI,
        string calldata tokenURI_
    ) external onlyRole(REGISTRAR_ROLE) returns (uint256 tokenId) {
        require(creator != address(0), "Invalid creator");
        require(creatorTokenId[creator] == 0, "Already minted");

        _ids.increment();
        tokenId = _ids.current();
        creatorTokenId[creator] = tokenId;

        _safeMint(creator, tokenId);
        _setTokenURI(tokenId, tokenURI_);

        profiles[tokenId] = Profile({
            name: name,
            category: category,
            avatarURI: avatarURI,
            createdAt: block.timestamp
        });

        emit CreatorRegistered(creator, tokenId, name, category, avatarURI);
    }

    /**
     * Update profile metadata for an existing NFT.
     * - Only the token owner or admin can update.
     * - Updates name, category, avatar URI, and tokenURI.
     */
    function updateProfile(
        uint256 tokenId,
        string calldata name,
        string calldata category,
        string calldata avatarURI,
        string calldata tokenURI_
    ) external {
        require(_ownerOf(tokenId) != address(0), "Nonexistent token");
        require(ownerOf(tokenId) == msg.sender || hasRole(DEFAULT_ADMIN_ROLE, msg.sender), "Not authorized");

        profiles[tokenId].name = name;
        profiles[tokenId].category = category;
        profiles[tokenId].avatarURI = avatarURI;
        _setTokenURI(tokenId, tokenURI_);
        emit ProfileUpdated(tokenId, name, category, avatarURI);
    }

    /// Convenience view: return the tier of a given token via ReputationManager
    function tierOfToken(uint256 tokenId) external view returns (string memory) {
        require(_ownerOf(tokenId) != address(0), "Nonexistent token");
        address creator = ownerOf(tokenId);
        return reputationManager.tierOf(creator);
    }

    /// Convenience view: return the score of a given token via ReputationManager
    function scoreOfToken(uint256 tokenId) external view returns (uint256) {
        require(_ownerOf(tokenId) != address(0), "Nonexistent token");
        address creator = ownerOf(tokenId);
        return reputationManager.scoreOf(creator);
    }
}
