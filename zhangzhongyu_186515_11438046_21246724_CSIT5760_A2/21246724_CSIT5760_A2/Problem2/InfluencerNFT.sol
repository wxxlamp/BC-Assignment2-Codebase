// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {

    uint256 private nextId = 1;

    // Each creator owns exactly one NFT
    mapping(address => uint256) public creatorToken;

    // Influence score per creator
    mapping(address => uint256) public influenceScore;

    // Reputation Manager (only this contract can update score)
    address public reputationManager;

    event CreatorRegistered(address indexed creator, uint256 tokenId, string uri);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    error AlreadyRegistered();
    error NotReputationManager();

    constructor() ERC721("Influencer Profile", "INFL") Ownable(msg.sender) {}

    modifier onlyReputationManager() {
        if (msg.sender != reputationManager) revert NotReputationManager();
        _;
    }

    function setReputationManager(address manager) external onlyOwner {
        reputationManager = manager;
    }

    /// Register as a creator by minting 1 profile NFT
    function registerCreator(string memory metadataURI) external {
        if (creatorToken[msg.sender] != 0) revert AlreadyRegistered();

        uint256 tokenId = nextId;
        nextId++;

        creatorToken[msg.sender] = tokenId;
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataURI);

        emit CreatorRegistered(msg.sender, tokenId, metadataURI);
    }

    /// Only ReputationManager can update influence scores
    function updateInfluence(address creator, uint256 points)
        external
        onlyReputationManager
    {
        require(creatorToken[creator] != 0, "Creator not registered");
        require(points > 0, "points must > 0");

        influenceScore[creator] += points;
        string memory tier = _computeTier(influenceScore[creator]);

        emit InfluenceUpdated(creator, influenceScore[creator], tier);
    }

    function getTier(address creator) external view returns (string memory) {
        return _computeTier(influenceScore[creator]);
    }

    function _computeTier(uint256 s) internal pure returns (string memory) {
        if (s >= 500) return "Gold";
        if (s >= 100) return "Silver";
        return "Bronze";
    }
}
