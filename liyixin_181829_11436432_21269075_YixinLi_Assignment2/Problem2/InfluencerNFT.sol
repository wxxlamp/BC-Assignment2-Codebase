// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";
import "@openzeppelin/contracts/utils/Base64.sol";

// Import custom contracts
import "./FanToken.sol";          
import "./ReputationManager.sol"; 

contract InfluencerNFT is ERC721, Ownable {
    using Strings for uint256;
    
    FanToken public fanToken;
    ReputationManager public reputationManager;
    
    uint256 private _tokenIdCounter;
    
    // Structure to store creator information
    struct CreatorInfo {
        string name;
        string category;
        string avatarURI;
        address creatorAddress;
        uint256 mintTime;
    }
    
    // Mappings to store creator data and track token ownership
    mapping(uint256 => CreatorInfo) public creatorInfo;
    mapping(address => uint256) public creatorToTokenId;
    
    // Cost in FanToken for different interactions
    uint256 public constant LIKE_COST = 100;
    uint256 public constant SHARE_COST = 200;
    uint256 public constant DONATION_BASE = 500;
    
    // Influence points awarded for different interactions
    uint256 public constant LIKE_POINTS = 100;
    uint256 public constant SHARE_POINTS = 300;
    
    // Event emitted when a new creator registers
    event CreatorRegistered(
        uint256 indexed tokenId,
        address indexed creator,
        string name,
        string category
    );
    
    // Event emitted when a fan interacts with a creator
    event Interaction(
        address indexed fan,
        address indexed creator,
        string action,
        uint256 pointsAdded,
        uint256 tokensSpent
    );
    
    constructor(
        address _fanToken,
        address _reputationManager,
        address initialOwner
    ) ERC721("InfluencerNFT", "INF") Ownable(initialOwner) {
        fanToken = FanToken(_fanToken);
        reputationManager = ReputationManager(_reputationManager);
        _tokenIdCounter = 1;
    }
    
    // Register a new creator and mint their profile NFT
    function registerCreator(
        string memory name,
        string memory category,
        string memory avatarURI
    ) external returns (uint256) {
        require(creatorToTokenId[msg.sender] == 0, "Creator already registered");
        
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;
        
        _mint(msg.sender, tokenId);
        
        creatorInfo[tokenId] = CreatorInfo({
            name: name,
            category: category,
            avatarURI: avatarURI,
            creatorAddress: msg.sender,
            mintTime: block.timestamp
        });
        
        creatorToTokenId[msg.sender] = tokenId;
        
        emit CreatorRegistered(tokenId, msg.sender, name, category);
        return tokenId;
    }
    
    // Like a creator (costs LIKE_COST FanToken)
    function likeCreator(address creator) external {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        require(creator != msg.sender, "Cannot interact with yourself");
        
        require(
            fanToken.transferFrom(msg.sender, address(this), LIKE_COST),
            "Token transfer failed"
        );
        
        reputationManager.updateScore(creator, LIKE_POINTS);
        
        emit Interaction(msg.sender, creator, "Like", LIKE_POINTS, LIKE_COST);
    }
    
    // Share a creator (costs SHARE_COST FanToken)
    function shareCreator(address creator) external {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        require(creator != msg.sender, "Cannot interact with yourself");
        
        require(
            fanToken.transferFrom(msg.sender, address(this), SHARE_COST),
            "Token transfer failed"
        );
        
        reputationManager.updateScore(creator, SHARE_POINTS);
        
        emit Interaction(msg.sender, creator, "Share", SHARE_POINTS, SHARE_COST);
    }
    
    // Donate to a creator (minimum DONATION_BASE FanToken)
    function donateToCreator(address creator, uint256 amount) external {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        require(creator != msg.sender, "Cannot interact with yourself");
        require(amount >= DONATION_BASE, "Donation too small");
        
        require(
            fanToken.transferFrom(msg.sender, creator, amount),
            "Token transfer failed"
        );
        
        uint256 points = amount / DONATION_BASE;
        reputationManager.updateScore(creator, points);
        
        emit Interaction(msg.sender, creator, "Donate", points, amount);
    }
    
    // Get creator information by address
    function getCreatorInfo(address creator) external view returns (CreatorInfo memory) {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not registered");
        return creatorInfo[tokenId];
    }
    
    // Get the current tier of a creator
    function getCreatorTier(address creator) external view returns (string memory) {
        (uint256 score, string memory tier) = reputationManager.getCreatorStats(creator);
        return tier;
    }
    
    // Generate the NFT metadata URI
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_ownerOf(tokenId) != address(0), "Token does not exist");
        
        CreatorInfo memory info = creatorInfo[tokenId];
        (uint256 score, string memory tier) = reputationManager.getCreatorStats(info.creatorAddress);
        
        string memory json = string(abi.encodePacked(
            '{"name": "', info.name, ' NFT",',
            '"description": "Influencer NFT for ', info.name, '",',
            '"image": "', info.avatarURI, '",',
            '"attributes": [',
            '{"trait_type": "Category", "value": "', info.category, '"},',
            '{"trait_type": "Tier", "value": "', tier, '"},',
            '{"trait_type": "Influence Score", "value": ', score.toString(), '},',
            '{"trait_type": "Mint Date", "value": ', uint256(info.mintTime).toString(), '}',
            ']}'
        ));
        
        return string(abi.encodePacked(
            "data:application/json;base64,",
            Base64.encode(bytes(json))
        ));
    }
    
    // Get the FanToken balance of the caller
    function getBalance() public view returns (uint256) {
        return fanToken.balanceOf(msg.sender);
    }
    
    // Withdraw accumulated FanTokens from the contract (owner only)
    function withdrawTokens() external onlyOwner {
        uint256 balance = fanToken.balanceOf(address(this));
        require(balance > 0, "No tokens to withdraw");
        require(fanToken.transfer(owner(), balance), "Transfer failed");
    }
    
    // Get the total number of registered creators
    function getTotalCreators() external view returns (uint256) {
        return _tokenIdCounter - 1;
    }
}