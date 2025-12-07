// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title InfluencerNFT
 * @dev ERC-721 NFT representing creator profiles with dynamic influence scores and tier system
 * @notice Each creator can mint one unique NFT representing their brand identity
 */
contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    // Token ID counter
    uint256 private _tokenIdCounter;
    
    // Tier enumeration
    enum Tier {
        None,      // Not registered
        Bronze,    // 0-999 influence
        Silver,    // 1000-4999 influence
        Gold       // 5000+ influence
    }
    
    // Creator profile structure
    struct CreatorProfile {
        uint256 tokenId;
        string name;
        string category;
        uint256 influenceScore;
        Tier tier;
        uint256 registeredAt;
        bool exists;
    }
    
    // Tier thresholds
    uint256 public constant SILVER_THRESHOLD = 1000;
    uint256 public constant GOLD_THRESHOLD = 5000;
    
    // Mappings
    mapping(address => CreatorProfile) public creators;
    mapping(uint256 => address) public tokenToCreator;
    mapping(address => bool) public authorizedManagers;
    
    // Events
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
        uint256 timestamp
    );
    
    event ManagerAuthorized(
        address indexed manager,
        bool authorized,
        uint256 timestamp
    );
    
    /**
     * @dev Constructor initializes the NFT collection
     */
    constructor() ERC721("InfluencerNFT", "INFNFT") Ownable(msg.sender) {
        // Owner is automatically authorized
        authorizedManagers[msg.sender] = true;
    }
    
    /**
     * @dev Modifier to restrict functions to authorized managers
     */
    modifier onlyAuthorized() {
        require(
            authorizedManagers[msg.sender] || msg.sender == owner(),
            "Not authorized"
        );
        _;
    }
    
    /**
     * @dev Register a new creator and mint their profile NFT
     * @param name Creator's display name
     * @param category Creator's content category (e.g., "Gaming", "Art", "Music")
     * @param metadataURI IPFS URI pointing to creator's metadata JSON
     * @return tokenId The minted token ID
     */
    function registerCreator(
        string memory name,
        string memory category,
        string memory metadataURI
    ) external returns (uint256) {
        require(!creators[msg.sender].exists, "Creator already registered");
        require(bytes(name).length > 0, "Name cannot be empty");
        require(bytes(category).length > 0, "Category cannot be empty");
        require(bytes(metadataURI).length > 0, "Metadata URI cannot be empty");
        
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;
        
        // Mint NFT to creator
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataURI);
        
        // Create creator profile
        creators[msg.sender] = CreatorProfile({
            tokenId: tokenId,
            name: name,
            category: category,
            influenceScore: 0,
            tier: Tier.Bronze,
            registeredAt: block.timestamp,
            exists: true
        });
        
        tokenToCreator[tokenId] = msg.sender;
        
        emit CreatorRegistered(
            msg.sender,
            tokenId,
            name,
            category,
            block.timestamp
        );
        
        emit InfluenceUpdated(
            msg.sender,
            0,
            "Bronze",
            block.timestamp
        );
        
        return tokenId;
    }
    
    /**
     * @dev Update creator's influence score (only authorized managers)
     * @param creator Address of the creator
     * @param points Points to add to influence score
     */
    function updateInfluence(
        address creator,
        uint256 points
    ) external onlyAuthorized {
        require(creators[creator].exists, "Creator not registered");
        require(points > 0, "Points must be greater than zero");
        
        CreatorProfile storage profile = creators[creator];
        Tier oldTier = profile.tier;
        
        // Update influence score
        profile.influenceScore += points;
        
        // Calculate new tier
        Tier newTier = calculateTier(profile.influenceScore);
        profile.tier = newTier;
        
        emit InfluenceUpdated(
            creator,
            profile.influenceScore,
            getTierName(newTier),
            block.timestamp
        );
        
        // Emit tier upgrade event if tier changed
        if (newTier != oldTier) {
            emit TierUpgraded(
                creator,
                getTierName(oldTier),
                getTierName(newTier),
                block.timestamp
            );
        }
    }
    
    /**
     * @dev Calculate tier based on influence score
     * @param score The influence score
     * @return The corresponding tier
     */
    function calculateTier(uint256 score) public pure returns (Tier) {
        if (score >= GOLD_THRESHOLD) {
            return Tier.Gold;
        } else if (score >= SILVER_THRESHOLD) {
            return Tier.Silver;
        } else {
            return Tier.Bronze;
        }
    }
    
    /**
     * @dev Get tier name as string
     * @param tier The tier enum value
     * @return The tier name
     */
    function getTierName(Tier tier) public pure returns (string memory) {
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        if (tier == Tier.Bronze) return "Bronze";
        return "None";
    }
    
    /**
     * @dev Authorize or revoke manager permissions
     * @param manager Address to authorize/revoke
     * @param authorized True to authorize, false to revoke
     */
    function setAuthorizedManager(
        address manager,
        bool authorized
    ) external onlyOwner {
        require(manager != address(0), "Invalid manager address");
        authorizedManagers[manager] = authorized;
        
        emit ManagerAuthorized(manager, authorized, block.timestamp);
    }
    
    /**
     * @dev Get creator profile information
     * @param creator Address of the creator
     * @return tokenId Token ID
     * @return name Creator name
     * @return category Creator category
     * @return influenceScore Current influence score
     * @return tier Current tier
     * @return registeredAt Registration timestamp
     */
    function getCreatorProfile(address creator) external view returns (
        uint256 tokenId,
        string memory name,
        string memory category,
        uint256 influenceScore,
        string memory tier,
        uint256 registeredAt
    ) {
        require(creators[creator].exists, "Creator not registered");
        
        CreatorProfile memory profile = creators[creator];
        return (
            profile.tokenId,
            profile.name,
            profile.category,
            profile.influenceScore,
            getTierName(profile.tier),
            profile.registeredAt
        );
    }
    
    /**
     * @dev Check if an address is a registered creator
     * @param creator Address to check
     * @return True if registered
     */
    function isCreator(address creator) external view returns (bool) {
        return creators[creator].exists;
    }
    
    /**
     * @dev Get total number of registered creators
     * @return Total count
     */
    function getTotalCreators() external view returns (uint256) {
        return _tokenIdCounter;
    }
    
    /**
     * @dev Prevent token transfers (soulbound NFT)
     * @notice Creator NFTs are non-transferable to maintain reputation integrity
     */
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal virtual override returns (address) {
        address from = _ownerOf(tokenId);
        
        // Allow minting (from == address(0))
        // Block transfers (from != address(0) && to != address(0))
        if (from != address(0) && to != address(0)) {
            revert("Creator NFTs are non-transferable");
        }
        
        return super._update(to, tokenId, auth);
    }
    
    // Override required functions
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
