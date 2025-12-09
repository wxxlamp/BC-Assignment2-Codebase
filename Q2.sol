// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title InfluencerNFT
 * @dev NFT-based influencer reputation platform with dynamic scoring
 */
contract InfluencerNFT is ERC721, Ownable {
    using Counters for Counters.Counter;
    
    Counters.Counter private _tokenIdCounter;
    
    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;
    uint256 public constant PLATINUM_THRESHOLD = 5000;
    
    // Tier definitions
    enum Tier { None, Bronze, Silver, Gold, Platinum }
    
    // Creator profile structure
    struct CreatorProfile {
        string name;
        string category;
        string avatarURI;
        uint256 influenceScore;
        Tier currentTier;
        uint256 createdAt;
        uint256 lastUpdated;
    }
    
    // Mappings
    mapping(uint256 => CreatorProfile) public creatorProfiles;
    mapping(address => uint256) public addressToTokenId;
    mapping(address => bool) public registeredCreators;
    
    // Events
    event CreatorRegistered(
        uint256 indexed tokenId,
        address indexed creator,
        string name,
        string category,
        string avatarURI
    );
    
    event InfluenceUpdated(
        uint256 indexed tokenId,
        address indexed creator,
        uint256 newScore,
        Tier newTier,
        uint256 pointsAdded
    );
    
    event TierPromoted(
        uint256 indexed tokenId,
        address indexed creator,
        Tier fromTier,
        Tier toTier
    );
    
    modifier onlyRegistered() {
        require(registeredCreators[msg.sender], "Creator not registered");
        _;
    }
    
    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Only ReputationManager can call");
        _;
    }
    
    address public reputationManager;
    
    constructor() ERC721("InfluencerReputation", "INFL") Ownable(msg.sender) {}
    
    function setReputationManager(address _manager) external onlyOwner {
        reputationManager = _manager;
    }
    
    /**
     * @dev Register as a creator and mint profile NFT
     */
    function registerCreator(
        string memory _name,
        string memory _category,
        string memory _avatarURI
    ) external returns (uint256) {
        require(!registeredCreators[msg.sender], "Creator already registered");
        require(bytes(_name).length > 0, "Name cannot be empty");
        
        uint256 tokenId = _tokenIdCounter.current();
        _tokenIdCounter.increment();
        
        _mint(msg.sender, tokenId);
        
        CreatorProfile memory newProfile = CreatorProfile({
            name: _name,
            category: _category,
            avatarURI: _avatarURI,
            influenceScore: 0,
            currentTier: Tier.None,
            createdAt: block.timestamp,
            lastUpdated: block.timestamp
        });
        
        creatorProfiles[tokenId] = newProfile;
        addressToTokenId[msg.sender] = tokenId;
        registeredCreators[msg.sender] = true;
        
        emit CreatorRegistered(tokenId, msg.sender, _name, _category, _avatarURI);
        
        return tokenId;
    }
    
    /**
     * @dev Update influence score (only callable by ReputationManager)
     */
    function updateInfluenceScore(
        address _creator,
        uint256 _points
    ) external onlyReputationManager returns (bool) {
        require(registeredCreators[_creator], "Creator not registered");
        
        uint256 tokenId = addressToTokenId[_creator];
        CreatorProfile storage profile = creatorProfiles[tokenId];
        
        Tier oldTier = profile.currentTier;
        
        profile.influenceScore += _points;
        profile.lastUpdated = block.timestamp;
        
        // Check for tier promotion
        Tier newTier = calculateTier(profile.influenceScore);
        bool tierChanged = (newTier != oldTier);
        
        if (tierChanged) {
            profile.currentTier = newTier;
            emit TierPromoted(tokenId, _creator, oldTier, newTier);
        }
        
        emit InfluenceUpdated(tokenId, _creator, profile.influenceScore, newTier, _points);
        
        return tierChanged;
    }
    
    /**
     * @dev Calculate tier based on score
     */
    function calculateTier(uint256 _score) public pure returns (Tier) {
        if (_score >= PLATINUM_THRESHOLD) return Tier.Platinum;
        if (_score >= GOLD_THRESHOLD) return Tier.Gold;
        if (_score >= SILVER_THRESHOLD) return Tier.Silver;
        if (_score >= BRONZE_THRESHOLD) return Tier.Bronze;
        return Tier.None;
    }
    
    /**
     * @dev Get creator profile by address
     */
    function getCreatorProfile(address _creator) external view returns (
        string memory name,
        string memory category,
        string memory avatarURI,
        uint256 influenceScore,
        Tier currentTier,
        uint256 createdAt,
        uint256 lastUpdated
    ) {
        require(registeredCreators[_creator], "Creator not registered");
        uint256 tokenId = addressToTokenId[_creator];
        CreatorProfile memory profile = creatorProfiles[tokenId];
        
        return (
            profile.name,
            profile.category,
            profile.avatarURI,
            profile.influenceScore,
            profile.currentTier,
            profile.createdAt,
            profile.lastUpdated
        );
    }
    
    /**
     * @dev Get token URI for NFT metadata
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        CreatorProfile memory profile = creatorProfiles[tokenId];
        
        // In production, this would point to IPFS JSON metadata
        return string(abi.encodePacked(
            "https://api.influencer-platform.com/metadata/",
            toString(tokenId)
        ));
    }
    
    /**
     * @dev Utility function to convert uint to string
     */
    function toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
    
    /**
     * @dev Get tier name as string
     */
    function getTierName(Tier _tier) public pure returns (string memory) {
        if (_tier == Tier.Platinum) return "Platinum";
        if (_tier == Tier.Gold) return "Gold";
        if (_tier == Tier.Silver) return "Silver";
        if (_tier == Tier.Bronze) return "Bronze";
        return "None";
    }
}

/**
 * @title ReputationManager
 * @dev Handles influence score updates and engagement tracking
 */
contract ReputationManager {
    InfluencerNFT public influencerNFT;
    
    // Engagement point values
    uint256 public constant LIKE_POINTS = 1;
    uint256 public constant SHARE_POINTS = 5;
    uint256 public constant COMMENT_POINTS = 2;
    uint256 public constant DONATION_POINTS = 10;
    uint256 public constant PURCHASE_POINTS = 15;
    
    // Engagement tracking
    struct Engagement {
        address fan;
        uint256 points;
        string action;
        uint256 timestamp;
    }
    
    mapping(address => Engagement[]) public creatorEngagements;
    
    // Events
    event EngagementRecorded(
        address indexed creator,
        address indexed fan,
        string action,
        uint256 points,
        uint256 timestamp
    );
    
    event InfluenceBoosted(
        address indexed creator,
        address indexed booster,
        uint256 points,
        uint256 newScore
    );
    
    modifier onlyRegisteredCreator(address _creator) {
        require(influencerNFT.registeredCreators(_creator), "Creator not registered");
        _;
    }
    
    constructor(address _influencerNFT) {
        influencerNFT = InfluencerNFT(_influencerNFT);
    }
    
    /**
     * @dev Record social engagement (like, share, comment)
     */
    function recordEngagement(
        address _creator,
        string memory _action
    ) external onlyRegisteredCreator(_creator) {
        uint256 points = getActionPoints(_action);
        require(points > 0, "Invalid action");
        
        // Update influence score
        bool tierChanged = influencerNFT.updateInfluenceScore(_creator, points);
        
        // Record engagement
        Engagement memory newEngagement = Engagement({
            fan: msg.sender,
            points: points,
            action: _action,
            timestamp: block.timestamp
        });
        
        creatorEngagements[_creator].push(newEngagement);
        
        emit EngagementRecorded(_creator, msg.sender, _action, points, block.timestamp);
    }
    
    /**
     * @dev Record donation with custom points
     */
    function recordDonation(
        address _creator,
        uint256 _amount
    ) external payable onlyRegisteredCreator(_creator) {
        require(_amount > 0, "Amount must be positive");
        
        uint256 points = (_amount / 0.001 ether) * DONATION_POINTS;
        if (points == 0) points = DONATION_POINTS;
        
        bool tierChanged = influencerNFT.updateInfluenceScore(_creator, points);
        
        Engagement memory newEngagement = Engagement({
            fan: msg.sender,
            points: points,
            action: "donation",
            timestamp: block.timestamp
        });
        
        creatorEngagements[_creator].push(newEngagement);
        
        emit EngagementRecorded(_creator, msg.sender, "donation", points, block.timestamp);
    }
    
    /**
     * @dev Boost influence with Fan Tokens (optional integration)
     */
    function boostInfluence(
        address _creator,
        uint256 _points
    ) external onlyRegisteredCreator(_creator) {
        require(_points > 0, "Points must be positive");
        require(_points <= 100, "Max 100 points per boost");
        
        bool tierChanged = influencerNFT.updateInfluenceScore(_creator, _points);
        
        emit InfluenceBoosted(_creator, msg.sender, _points, 
            getCreatorScore(_creator) + _points);
    }
    
    /**
     * @dev Get points for specific action
     */
    function getActionPoints(string memory _action) public pure returns (uint256) {
        if (keccak256(bytes(_action)) == keccak256(bytes("like"))) return LIKE_POINTS;
        if (keccak256(bytes(_action)) == keccak256(bytes("share"))) return SHARE_POINTS;
        if (keccak256(bytes(_action)) == keccak256(bytes("comment"))) return COMMENT_POINTS;
        if (keccak256(bytes(_action)) == keccak256(bytes("purchase"))) return PURCHASE_POINTS;
        return 0;
    }
    
    /**
     * @dev Get creator's current score
     */
    function getCreatorScore(address _creator) public view returns (uint256) {
        (, , , uint256 score, , , ) = influencerNFT.getCreatorProfile(_creator);
        return score;
    }
    
    /**
     * @dev Get engagement history for a creator
     */
    function getEngagementHistory(
        address _creator
    ) external view returns (Engagement[] memory) {
        return creatorEngagements[_creator];
    }
    
    /**
     * @dev Get total engagements count
     */
    function getTotalEngagements(address _creator) external view returns (uint256) {
        return creatorEngagements[_creator].length;
    }
}

/**
 * @title FanToken
 * @dev ERC-20 token for fan engagement and rewards
 */
contract FanToken is ERC20, Ownable {
    address public reputationManager;
    address public influencerNFT;
    
    uint256 public constant TOKENS_PER_ETH = 1000;
    uint256 public constant BOOST_COST = 10;
    
    event TokensPurchased(address indexed buyer, uint256 ethAmount, uint256 tokenAmount);
    event InfluenceBoosted(address indexed creator, address indexed fan, uint256 points, uint256 tokenCost);
    
    constructor(address _reputationManager, address _influencerNFT) 
        ERC20("FanToken", "FAN") 
        Ownable(msg.sender) 
    {
        reputationManager = _reputationManager;
        influencerNFT = _influencerNFT;
        
        // Initial supply for rewards
        _mint(msg.sender, 1000000 * 10**decimals());
    }
    
    /**
     * @dev Purchase fan tokens with ETH
     */
    function purchaseTokens() external payable {
        require(msg.value > 0, "Must send ETH to purchase tokens");
        
        uint256 tokenAmount = msg.value * TOKENS_PER_ETH;
        _mint(msg.sender, tokenAmount);
        
        emit TokensPurchased(msg.sender, msg.value, tokenAmount);
    }
    
    /**
     * @dev Airdrop tokens to creator's fans (simplified)
     */
    function airdropToFans(address[] memory _fans, uint256 _amount) external {
        // 简化版本，实际需要验证创作者身份
        require(_amount > 0, "Amount must be positive");
        
        for (uint i = 0; i < _fans.length; i++) {
            _mint(_fans[i], _amount);
        }
    }
    
    /**
     * @dev Withdraw collected ETH
     */
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH to withdraw");
        payable(owner()).transfer(balance);
    }
}