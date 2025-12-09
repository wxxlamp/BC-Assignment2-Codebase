// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title InfluencerNFT
 * @dev ERC-721 NFT for creator identity with metadata, tier system, and event logging
 */
contract InfluencerNFT is ERC721, Ownable {
    uint256 private _tokenIdCounter;

    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 0;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 750;
    uint256 public constant MAX_REPUTATION_SCORE = 1000;

    // Struct to store influencer metadata
    struct InfluencerData {
        string name;
        string category;
        string avatarURI;
        uint256 reputationScore;
        uint256 endorsementCount;
        uint256 contentQualityScore;
        uint256 engagementScore;
        bool isActive;
        uint256 registrationTime;
    }

    // Mapping from token ID to influencer data
    mapping(uint256 => InfluencerData) public influencers;
    
    // Mapping from address to token ID
    mapping(address => uint256) public influencerTokenId;
    
    // Address of ReputationManager contract
    address public reputationManager;

    // Events - Reputation Immutable Log
    event InfluencerRegistered(
        address indexed influencer, 
        uint256 indexed tokenId, 
        string name, 
        string category,
        uint256 timestamp
    );
    event ReputationScoreIncreased(
        uint256 indexed tokenId, 
        uint256 oldScore, 
        uint256 newScore,
        string reason,
        uint256 timestamp
    );
    event TierPromoted(
        uint256 indexed tokenId, 
        string oldTier, 
        string newTier,
        uint256 timestamp
    );
    event InfluencerDeactivated(uint256 indexed tokenId, uint256 timestamp);
    event InfluencerReactivated(uint256 indexed tokenId, uint256 timestamp);

    constructor() ERC721("InfluencerNFT", "INFT") Ownable(msg.sender) {}

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Only ReputationManager can call");
        _;
    }

    /**
     * @dev Set the ReputationManager contract address (only owner)
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        require(_reputationManager != address(0), "Invalid address");
        reputationManager = _reputationManager;
    }

    /**
     * @dev Register a new creator and mint NFT
     * @param _name Creator name
     * @param _category Creator category (e.g., "Gaming", "Art", "Music")
     * @param _avatarURI URI to avatar metadata
     */
    function registerInfluencer(
        string memory _name, 
        string memory _category,
        string memory _avatarURI
    ) public returns (uint256) {
        require(influencerTokenId[msg.sender] == 0, "Already registered");
        require(bytes(_name).length > 0, "Name cannot be empty");

        _tokenIdCounter++;
        uint256 newTokenId = _tokenIdCounter;

        _safeMint(msg.sender, newTokenId);
        
        influencers[newTokenId] = InfluencerData({
            name: _name,
            category: _category,
            avatarURI: _avatarURI,
            reputationScore: 100, // Starting score (Bronze tier)
            endorsementCount: 0,
            contentQualityScore: 50,
            engagementScore: 50,
            isActive: true,
            registrationTime: block.timestamp
        });

        influencerTokenId[msg.sender] = newTokenId;

        emit InfluencerRegistered(msg.sender, newTokenId, _name, _category, block.timestamp);
        return newTokenId;
    }

    /**
     * @dev Update reputation score (only ReputationManager)
     */
    function updateReputationScore(
        uint256 _tokenId, 
        uint256 _newScore,
        string memory _reason
    ) external onlyReputationManager {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        
        uint256 oldScore = influencers[_tokenId].reputationScore;
        string memory oldTier = getTier(_tokenId);
        
        influencers[_tokenId].reputationScore = _newScore;
        
        // Emit reputation increase event
        emit ReputationScoreIncreased(_tokenId, oldScore, _newScore, _reason, block.timestamp);
        
        // Check for tier promotion
        string memory newTier = getTier(_tokenId);
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierPromoted(_tokenId, oldTier, newTier, block.timestamp);
        }
    }

    /**
     * @dev Update endorsement count (only ReputationManager)
     */
    function incrementEndorsementCount(uint256 _tokenId) external onlyReputationManager {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        influencers[_tokenId].endorsementCount++;
    }

    /**
     * @dev Update content quality score (only ReputationManager)
     */
    function updateContentQuality(uint256 _tokenId, uint256 _score) external onlyReputationManager {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        influencers[_tokenId].contentQualityScore = _score;
    }

    /**
     * @dev Update engagement score (only ReputationManager)
     */
    function updateEngagementScore(uint256 _tokenId, uint256 _score) external onlyReputationManager {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        influencers[_tokenId].engagementScore = _score;
    }

    /**
     * @dev Deactivate an influencer (only owner)
     */
    function deactivateInfluencer(uint256 _tokenId) external onlyOwner {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        require(influencers[_tokenId].isActive, "Already inactive");
        
        influencers[_tokenId].isActive = false;
        emit InfluencerDeactivated(_tokenId, block.timestamp);
    }

    /**
     * @dev Reactivate an influencer (only owner)
     */
    function reactivateInfluencer(uint256 _tokenId) external onlyOwner {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        require(!influencers[_tokenId].isActive, "Already active");
        
        influencers[_tokenId].isActive = true;
        emit InfluencerReactivated(_tokenId, block.timestamp);
    }

    /**
     * @dev Get influencer tier based on reputation score
     */
    function getTier(uint256 _tokenId) public view returns (string memory) {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        uint256 score = influencers[_tokenId].reputationScore;
        
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    /**
     * @dev Get complete influencer data
     */
    function getInfluencerData(uint256 _tokenId) external view returns (
        string memory name,
        string memory category,
        string memory avatarURI,
        uint256 reputationScore,
        uint256 endorsementCount,
        uint256 contentQualityScore,
        uint256 engagementScore,
        bool isActive,
        uint256 registrationTime
    ) {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        InfluencerData memory data = influencers[_tokenId];
        return (
            data.name,
            data.category,
            data.avatarURI,
            data.reputationScore,
            data.endorsementCount,
            data.contentQualityScore,
            data.engagementScore,
            data.isActive,
            data.registrationTime
        );
    }

    /**
     * @dev Get total number of registered influencers
     */
    function getTotalInfluencers() external view returns (uint256) {
        return _tokenIdCounter;
    }

    /**
     * @dev Get token ID by address
     */
    function getTokenIdByAddress(address _influencer) external view returns (uint256) {
        return influencerTokenId[_influencer];
    }

    /**
     * @dev Override transfer to make NFT soul-bound (non-transferable)
     */
    function _update(address to, uint256 tokenId, address auth) 
        internal 
        virtual 
        override 
        returns (address) 
    {
        address from = _ownerOf(tokenId);
        // Allow minting (from == 0) but prevent transfers (from != 0 && to != 0)
        if (from != address(0) && to != address(0)) {
            revert("Soul-bound: Transfer not allowed");
        }
        return super._update(to, tokenId, auth);
    }

    /**
     * @dev Check if influencer is active
     */
    function isInfluencerActive(uint256 _tokenId) external view returns (bool) {
        require(_tokenId > 0 && _tokenId <= _tokenIdCounter, "Invalid token ID");
        return influencers[_tokenId].isActive;
    }
}
