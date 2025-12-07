// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title InfluencerNFT
 * @dev Stores creator identity, reputation score, and tier logic.
 */
contract InfluencerNFT is ERC721URIStorage, Ownable {
    using Strings for uint256;

    struct CreatorProfile {
        string handle;
        uint256 influenceScore;
        string category;
    }

    uint256 public nextTokenId;
    address public reputationManager;

    // Mapping from Token ID to Profile Data
    mapping(uint256 => CreatorProfile) public profiles;
    // Mapping from Address to Token ID (One profile per address)
    mapping(address => uint256) public creatorToId;
    // Mapping to check if address has a profile
    mapping(address => bool) public hasProfile;

    // Events
    event CreatorRegistered(address indexed creator, uint256 tokenId, string handle);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierChanged(address indexed creator, string oldTier, string newTier);

    modifier onlyManager() {
        require(msg.sender == reputationManager || msg.sender == owner(), "Caller is not manager");
        _;
    }

    constructor() ERC721("InfluencerIdentity", "INFL") Ownable(msg.sender) {}

    function setReputationManager(address _manager) external onlyOwner {
        reputationManager = _manager;
    }

    /**
     * @dev Registers a new creator and mints their ID NFT.
     * @param _handle The creator's username.
     * @param _category The content category (e.g., Gaming, Art).
     * @param _tokenURI IPFS link to static metadata (avatar, bio).
     */
    function registerCreator(string memory _handle, string memory _category, string memory _tokenURI) external {
        require(!hasProfile[msg.sender], "Creator already registered");

        uint256 tokenId = nextTokenId++;
        _mint(msg.sender, tokenId);
        _setTokenURI(tokenId, _tokenURI);

        profiles[tokenId] = CreatorProfile({
            handle: _handle,
            influenceScore: 0,
            category: _category
        });

        creatorToId[msg.sender] = tokenId;
        hasProfile[msg.sender] = true;

        emit CreatorRegistered(msg.sender, tokenId, _handle);
    }

    /**
     * @dev Updates the score. callable only by the ReputationManager.
     */
    function updateScore(address _creator, uint256 _pointsToAdd) external onlyManager {
        require(hasProfile[_creator], "Creator does not exist");
        
        uint256 tokenId = creatorToId[_creator];
        uint256 oldScore = profiles[tokenId].influenceScore;
        string memory oldTier = getTier(oldScore);

        // Update Score
        profiles[tokenId].influenceScore += _pointsToAdd;
        uint256 newScore = profiles[tokenId].influenceScore;
        string memory newTier = getTier(newScore);

        emit InfluenceUpdated(_creator, newScore, newTier);

        // Check if Tier changed
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierChanged(_creator, oldTier, newTier);
        }
    }

    /**
     * @dev dynamic Tier calculation based on thresholds.
     */
    function getTier(uint256 _score) public pure returns (string memory) {
        if (_score >= 1000) return "Gold";
        if (_score >= 500) return "Silver";
        return "Bronze";
    }

    function getCreatorScore(address _creator) external view returns (uint256) {
        require(hasProfile[_creator], "Creator not found");
        return profiles[creatorToId[_creator]].influenceScore;
    }
}