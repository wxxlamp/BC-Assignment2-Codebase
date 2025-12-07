// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    uint256 public nextTokenId;
    mapping(address => uint256) public creatorToTokenId;
    mapping(uint256 => string) public tokenTier;

    // Event emitted when creator tier changes
    event TierUpdated(address indexed creator, uint256 tokenId, string newTier);

    constructor() ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {}

    // Mint a new profile NFT for a creator
    function mintProfileNFT(string memory uri) external {
        require(creatorToTokenId[msg.sender] == 0, "Profile already exists");

        nextTokenId++;
        uint256 tokenId = nextTokenId;

        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, uri);

        creatorToTokenId[msg.sender] = tokenId;
        tokenTier[tokenId] = "Bronze"; // Default tier
    }

    // Update tier, only callable by ReputationManager
    function updateTier(address creator, string memory newTier) external onlyOwner {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator NFT does not exist");

        tokenTier[tokenId] = newTier;
        emit TierUpdated(creator, tokenId, newTier);
    }

    // Get tier of a creator
    function getTier(address creator) external view returns (string memory) {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator NFT does not exist");
        return tokenTier[tokenId];
    }
}
