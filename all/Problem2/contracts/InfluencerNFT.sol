// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title InfluencerNFT
 * @dev NFT-based influencer reputation platform with dynamic tier system
 */
contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    uint256 private _tokenIdCounter;
    
    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 0;
    uint256 public constant SILVER_THRESHOLD = 1000;
    uint256 public constant GOLD_THRESHOLD = 5000;
    
    // Creator profile structure
    struct CreatorProfile {
        string name;
        string category;
        uint256 influenceScore;
        uint256 createdAt;
        bool exists;
    }
    
    // Mappings
    mapping(uint256 => CreatorProfile) public creatorProfiles;
    mapping(address => uint256) public creatorToTokenId;
    mapping(address => bool) public isCreator;
    
    // Authorized reputation managers
    mapping(address => bool) public reputationManagers;
    
    // Events
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId, string name, string category);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierUpgraded(address indexed creator, string newTier, uint256 score);
    event ReputationManagerAdded(address indexed manager);
    event ReputationManagerRemoved(address indexed manager);
    
    constructor() ERC721("InfluencerNFT", "INFNFT") Ownable(msg.sender) {
        // Owner is automatically a reputation manager
        reputationManagers[msg.sender] = true;
    }
    
    /**
     * @dev Modifier to restrict functions to reputation managers
     */
    modifier onlyReputationManager() {
        require(reputationManagers[msg.sender], "Not authorized reputation manager");
        _;
    }
    
    /**
     * @dev Register a new creator and mint their profile NFT
     * @param name Creator's name
     * @param category Creator's category (e.g., "Gaming", "Music", "Art")
     * @param metadataURI IPFS URI for creator's avatar/metadata
     */
    function registerCreator(
        string memory name,
        string memory category,
        string memory metadataURI
    ) public returns (uint256) {
        require(!isCreator[msg.sender], "Already registered as creator");
        require(bytes(name).length > 0, "Name cannot be empty");
        require(bytes(category).length > 0, "Category cannot be empty");
        
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;
        
        // Set state variables before external calls (Checks-Effects-Interactions pattern)
        creatorProfiles[tokenId] = CreatorProfile({
            name: name,
            category: category,
            influenceScore: 0,
            createdAt: block.timestamp,
            exists: true
        });
        
        creatorToTokenId[msg.sender] = tokenId;
        isCreator[msg.sender] = true;
        
        // External calls last
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataURI);
        
        emit CreatorRegistered(msg.sender, tokenId, name, category);
        emit InfluenceUpdated(msg.sender, 0, "Bronze");
        
        return tokenId;
    }
    
    /**
     * @dev Update a creator's influence score
     * @param creator Creator's address
     * @param points Points to add to influence score
     */
    function updateInfluenceScore(address creator, uint256 points) external onlyReputationManager {
        require(isCreator[creator], "Not a registered creator");
        
        uint256 tokenId = creatorToTokenId[creator];
        CreatorProfile storage profile = creatorProfiles[tokenId];
        
        string memory oldTier = getTier(profile.influenceScore);
        profile.influenceScore += points;
        string memory newTier = getTier(profile.influenceScore);
        
        emit InfluenceUpdated(creator, profile.influenceScore, newTier);
        
        // Check if tier upgraded
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierUpgraded(creator, newTier, profile.influenceScore);
        }
    }
    
    /**
     * @dev Get the tier based on influence score
     * @param score Influence score
     * @return Tier name
     */
    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }
    
    /**
     * @dev Get creator's current tier
     * @param creator Creator's address
     * @return Current tier
     */
    function getCreatorTier(address creator) public view returns (string memory) {
        require(isCreator[creator], "Not a registered creator");
        uint256 tokenId = creatorToTokenId[creator];
        return getTier(creatorProfiles[tokenId].influenceScore);
    }
    
    /**
     * @dev Get creator's profile information
     * @param creator Creator's address
     */
    function getCreatorProfile(address creator) public view returns (
        string memory name,
        string memory category,
        uint256 influenceScore,
        string memory tier,
        uint256 createdAt
    ) {
        require(isCreator[creator], "Not a registered creator");
        uint256 tokenId = creatorToTokenId[creator];
        CreatorProfile memory profile = creatorProfiles[tokenId];
        
        return (
            profile.name,
            profile.category,
            profile.influenceScore,
            getTier(profile.influenceScore),
            profile.createdAt
        );
    }
    
    /**
     * @dev Add a reputation manager
     * @param manager Address to add as reputation manager
     */
    function addReputationManager(address manager) external onlyOwner {
        require(manager != address(0), "Invalid address");
        require(!reputationManagers[manager], "Already a manager");
        
        reputationManagers[manager] = true;
        emit ReputationManagerAdded(manager);
    }
    
    /**
     * @dev Remove a reputation manager
     * @param manager Address to remove
     */
    function removeReputationManager(address manager) external onlyOwner {
        require(reputationManagers[manager], "Not a manager");
        
        reputationManagers[manager] = false;
        emit ReputationManagerRemoved(manager);
    }
    
    /**
     * @dev Get total number of creators
     */
    function getTotalCreators() public view returns (uint256) {
        return _tokenIdCounter;
    }
    
    /**
     * @dev Override required by Solidity for multiple inheritance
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
     * @dev Override required by Solidity for multiple inheritance
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
    
    /**
     * @dev Prevent NFT transfers to maintain creator identity
     */
    function _update(address to, uint256 tokenId, address auth)
        internal
        override
        returns (address)
    {
        address from = _ownerOf(tokenId);
        
        // Allow minting (from == address(0))
        // Prevent transfers after minting
        if (from != address(0)) {
            require(to == address(0), "Creator NFTs are non-transferable");
        }
        
        return super._update(to, tokenId, auth);
    }
}
