// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title InfluencerNFT
 * @dev Soulbound NFT representing creator brand identity with dynamic influence scoring
 * 
 * CORE FEATURES:
 * - Soulbound (non-transferable) profile NFTs
 * - Creator registration with name and category
 * - Three-tier reputation system (Bronze/Silver/Gold)
 * - Dynamic influence score updates
 * - Tier upgrade events
 * 
 * TIER THRESHOLDS:
 * - Bronze: 0-999 points
 * - Silver: 1000-4999 points
 * - Gold: 5000+ points
 */
contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    
    // ============================================
    // STATE VARIABLES
    // ============================================
    
    uint256 private _nextTokenId;
    
    // Tier thresholds
    uint256 public constant SILVER_THRESHOLD = 1000;
    uint256 public constant GOLD_THRESHOLD = 5000;
    
    // ============================================
    // STRUCTS & ENUMS
    // ============================================
    
    struct CreatorProfile {
        string name;
        string category;
        uint256 influenceScore;
        uint256 tokenId;
        uint256 registrationTime;
    }
    
    enum InfluenceTier { Bronze, Silver, Gold }
    
    // ============================================
    // STORAGE MAPPINGS
    // ============================================
    
    mapping(address => CreatorProfile) public creators;
    mapping(address => bool) public isRegistered;
    mapping(uint256 => address) private tokenToCreator;
    mapping(address => bool) public approvedOracles;
    
    // ============================================
    // EVENTS
    // ============================================
    
    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        uint256 timestamp
    );
    
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier,
        uint256 timestamp
    );
    
    event TierUpgraded(
        address indexed creator,
        string fromTier,
        string toTier,
        uint256 score,
        uint256 timestamp
    );
    
    event MetadataUpdated(
        address indexed creator,
        uint256 indexed tokenId,
        string newURI
    );
    
    event OracleStatusChanged(address indexed oracle, bool status);
    
    // ============================================
    // MODIFIERS
    // ============================================
    
    modifier onlyRegistered() {
        require(isRegistered[msg.sender], "Creator not registered");
        _;
    }
    
    modifier onlyOracle() {
        require(
            approvedOracles[msg.sender] || msg.sender == owner(),
            "Not authorized oracle"
        );
        _;
    }
    
    // ============================================
    // CONSTRUCTOR
    // ============================================
    
    constructor() ERC721("InfluencerNFT", "INFNFT") Ownable(msg.sender) {
        approvedOracles[msg.sender] = true;
    }
    
    // ============================================
    // CORE FUNCTIONS
    // ============================================
    
    /**
     * @dev Register as creator and mint soulbound profile NFT
     * @param _name Creator display name
     * @param _category Content category (e.g., "Gaming", "Music")
     * @param _metadataURI IPFS URI for NFT metadata
     * @return tokenId Token ID of minted NFT
     */
    function mintProfile(
        string memory _name,
        string memory _category,
        string memory _metadataURI
    ) external returns (uint256 tokenId) {
        require(!isRegistered[msg.sender], "Already registered");
        require(bytes(_name).length > 0, "Name required");
        require(bytes(_category).length > 0, "Category required");
        
        tokenId = _nextTokenId++;
        
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, _metadataURI);
        
        creators[msg.sender] = CreatorProfile({
            name: _name,
            category: _category,
            influenceScore: 0,
            tokenId: tokenId,
            registrationTime: block.timestamp
        });
        
        isRegistered[msg.sender] = true;
        tokenToCreator[tokenId] = msg.sender;
        
        emit CreatorRegistered(msg.sender, tokenId, _name, _category, block.timestamp);
        emit InfluenceUpdated(msg.sender, 0, "Bronze", block.timestamp);
    }
    
    /**
     * @dev Update creator influence score (oracle-only)
     * @param _creator Address of creator
     * @param _points Points to add
     */
    function updateScore(address _creator, uint256 _points) external onlyOracle {
        require(isRegistered[_creator], "Creator not registered");
        
        InfluenceTier oldTier = getCreatorTier(_creator);
        
        creators[_creator].influenceScore += _points;
        
        InfluenceTier newTier = getCreatorTier(_creator);
        
        emit InfluenceUpdated(
            _creator,
            creators[_creator].influenceScore,
            getTierString(newTier),
            block.timestamp
        );
        
        if (newTier != oldTier) {
            emit TierUpgraded(
                _creator,
                getTierString(oldTier),
                getTierString(newTier),
                creators[_creator].influenceScore,
                block.timestamp
            );
        }
    }
    
    /**
     * @dev Update NFT metadata URI
     * @param _newURI New IPFS metadata URI
     */
    function updateMetadata(string memory _newURI) external onlyRegistered {
        uint256 tokenId = creators[msg.sender].tokenId;
        _setTokenURI(tokenId, _newURI);
        emit MetadataUpdated(msg.sender, tokenId, _newURI);
    }
    
    // ============================================
    // TIER CALCULATION
    // ============================================
    
    /**
     * @dev Get creator's current tier
     * @param _creator Address of the creator
     * @return Current influence tier
     */
    function getCreatorTier(address _creator) public view returns (InfluenceTier) {
        uint256 score = creators[_creator].influenceScore;
        if (score >= GOLD_THRESHOLD) return InfluenceTier.Gold;
        if (score >= SILVER_THRESHOLD) return InfluenceTier.Silver;
        return InfluenceTier.Bronze;
    }
    
    /**
     * @dev Convert tier enum to string
     * @param _tier Tier enum value
     * @return Tier name as string
     */
    function getTierString(InfluenceTier _tier) public pure returns (string memory) {
        if (_tier == InfluenceTier.Gold) return "Gold";
        if (_tier == InfluenceTier.Silver) return "Silver";
        return "Bronze";
    }
    
    // ============================================
    // VIEW FUNCTIONS
    // ============================================
    
    /**
     * @dev Get complete creator profile
     * @param _creator Address of the creator
     * @return name Creator display name
     * @return category Content category
     * @return score Current influence score
     * @return tier Current tier as string
     * @return tokenId Associated NFT token ID
     * @return registrationTime Unix timestamp of registration
     */
    function getCreatorProfile(address _creator) external view returns (
        string memory name,
        string memory category,
        uint256 score,
        string memory tier,
        uint256 tokenId,
        uint256 registrationTime
    ) {
        require(isRegistered[_creator], "Creator not registered");
        CreatorProfile memory profile = creators[_creator];
        return (
            profile.name,
            profile.category,
            profile.influenceScore,
            getTierString(getCreatorTier(_creator)),
            profile.tokenId,
            profile.registrationTime
        );
    }
    
    /**
     * @dev Check if address has a profile
     * @param _creator Address to check
     * @return True if creator is registered
     */
    function hasProfile(address _creator) external view returns (bool) {
        return isRegistered[_creator];
    }
    
    /**
     * @dev Get creator's influence score
     * @param _creator Address of the creator
     * @return Current influence score
     */
    function getInfluenceScore(address _creator) external view returns (uint256) {
        require(isRegistered[_creator], "Creator not registered");
        return creators[_creator].influenceScore;
    }
    
    // ============================================
    // ADMIN FUNCTIONS
    // ============================================
    
    /**
     * @dev Set oracle approval status
     * @param _oracle Oracle address
     * @param _status Approval status
     */
    function setOracle(address _oracle, bool _status) external onlyOwner {
        require(_oracle != address(0), "Invalid oracle address");
        approvedOracles[_oracle] = _status;
        emit OracleStatusChanged(_oracle, _status);
    }
    
    // ============================================
    // SOULBOUND MECHANISM
    // ============================================
    
    /**
     * @dev Override to prevent transfers (soulbound)
     * @param to Recipient address
     * @param tokenId Token ID being transferred
     * @param auth Address authorized to perform transfer
     * @return from Previous owner address
     */
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override returns (address from) {
        from = _ownerOf(tokenId);
        
        if (from != address(0) && to != address(0)) {
            revert("Soulbound token - transfers disabled");
        }
        
        return super._update(to, tokenId, auth);
    }
    
    // ============================================
    // REQUIRED OVERRIDES
    // ============================================
    
    /**
     * @dev Get token metadata URI
     * @param tokenId Token ID to query
     * @return URI string
     */
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }
    
    /**
     * @dev Check interface support
     * @param interfaceId Interface identifier
     * @return True if interface is supported
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
