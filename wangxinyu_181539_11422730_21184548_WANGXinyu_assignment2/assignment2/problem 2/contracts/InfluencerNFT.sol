// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    // ================= VARIABLES =================
    uint256 public nextTokenId;
    IERC20 public fanToken;

    // Mapping from Creator Address -> NFT ID
    mapping(address => uint256) public creatorToTokenId;
    // Mapping from NFT ID -> Influence Score
    mapping(uint256 => uint256) public influenceScores;

    // Thresholds for Tiers
    uint256 public constant SILVER_THRESHOLD = 100;
    uint256 public constant GOLD_THRESHOLD = 500;

    // ================= EVENTS =================
    event CreatorRegistered(address indexed creator, uint256 tokenId, string name);
    event InfluenceUpdated(address indexed creator, uint256 tokenId, uint256 newScore, string tier);
    event FanBoosted(address indexed fan, address indexed creator, uint256 amount);

    constructor(address _fanToken) ERC721("InfluencerIdentity", "INFL") Ownable(msg.sender) {
        fanToken = IERC20(_fanToken);
        nextTokenId = 1;
    }

    // ================= CORE LOGIC =================

    /**
     * @dev Register a new creator profile by minting an NFT.
     * @param tokenURI Metadata URI (IPFS link containing name, bio, avatar).
     */
    function registerCreator(string memory tokenURI) external {
        require(creatorToTokenId[msg.sender] == 0, "Creator already registered");

        uint256 tokenId = nextTokenId++;
        _mint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI);

        creatorToTokenId[msg.sender] = tokenId;
        influenceScores[tokenId] = 0; // Start with 0 score

        emit CreatorRegistered(msg.sender, tokenId, "New Creator");
    }

    /**
     * @dev Fans spend FanTokens to boost a creator's score.
     *      1 Token = 1 Score point (simplified).
     */
    function boostCreator(address creator, uint256 amount) external {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not found");
        require(amount > 0, "Amount must be > 0");

        // Transfer FanTokens from fan to this contract (or burn them)
        // Need to approve first!
        fanToken.transferFrom(msg.sender, address(this), amount);

        // Increase Score
        influenceScores[tokenId] += amount;

        // Emit Event with new Tier
        string memory currentTier = getTier(influenceScores[tokenId]);
        emit InfluenceUpdated(creator, tokenId, influenceScores[tokenId], currentTier);
        emit FanBoosted(msg.sender, creator, amount);
    }

    /**
     * @dev Admin can manually update score (simulating off-chain social verification).
     */
    function updateScore(address creator, uint256 points) external onlyOwner {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not found");

        influenceScores[tokenId] += points;
        
        string memory currentTier = getTier(influenceScores[tokenId]);
        emit InfluenceUpdated(creator, tokenId, influenceScores[tokenId], currentTier);
    }

    // ================= VIEW FUNCTIONS =================

    function getCreatorScore(address creator) external view returns (uint256) {
        return influenceScores[creatorToTokenId[creator]];
    }

    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) return "Gold";
        if (score >= SILVER_THRESHOLD) return "Silver";
        return "Bronze";
    }
    
    function getCreatorTier(address creator) external view returns (string memory) {
        uint256 score = influenceScores[creatorToTokenId[creator]];
        return getTier(score);
    }
}
