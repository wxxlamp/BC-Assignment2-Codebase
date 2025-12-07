// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721, Ownable {
    mapping(uint256 => uint256) public influenceScores;
    mapping(address => uint256) public creatorTokens;
    address public reputationManager;
    uint256 private _tokenIdCounter;
    string private _baseTokenURI;
    
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;
    
    event NFTMinted(address indexed creator, uint256 tokenId, string metadataURI);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    constructor(string memory baseURI) ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {
        _baseTokenURI = baseURI;
    }

    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
    }

    modifier onlyAuthorized() {
        require(msg.sender == owner() || msg.sender == reputationManager, "Not authorized");
        _;
    }

    function mintCreatorNFT(string memory metadataURI) external {
        require(creatorTokens[msg.sender] == 0, "Creator already has NFT");
        _tokenIdCounter++;
        uint256 newTokenId = _tokenIdCounter;
        _mint(msg.sender, newTokenId);
        creatorTokens[msg.sender] = newTokenId;
        influenceScores[newTokenId] = 10;
        emit NFTMinted(msg.sender, newTokenId, metadataURI);
        emit InfluenceUpdated(msg.sender, 10, "Bronze");
    }

    function updateInfluenceScore(address creator, uint256 points) external onlyAuthorized {
        uint256 tokenId = creatorTokens[creator];
        require(tokenId != 0, "Creator does not have NFT");
        uint256 newScore = influenceScores[tokenId] + points;
        influenceScores[tokenId] = newScore;
        string memory newTier = getTier(newScore);
        emit InfluenceUpdated(creator, newScore, newTier);
    }

    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) return "Gold";
        if (score >= SILVER_THRESHOLD) return "Silver";
        if (score >= BRONZE_THRESHOLD) return "Bronze";
        return "Newcomer";
    }

    function getCreatorTier(address creator) external view returns (string memory) {
        uint256 tokenId = creatorTokens[creator];
        require(tokenId != 0, "Creator does not have NFT");
        return getTier(influenceScores[tokenId]);
    }

    function _baseURI() internal view virtual override returns (string memory) {
        return _baseTokenURI;
    }
}