// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    uint256 public tokenCounter;
    address public reputationManager;

    event CreatorProfileMinted(address indexed creator, uint256 indexed tokenId, string metadataURI);

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Not reputation manager");
        _;
    }

    constructor(address initialOwner)
        ERC721("InfluencerProfile", "INFP")
        Ownable(initialOwner)
    {}

    // Set ReputationManager contract address (one-time by owner)
    function setReputationManager(address _reputationManager) external onlyOwner {
        require(reputationManager == address(0), "Already set");
        reputationManager = _reputationManager;
    }

    // Mint profile NFT (one per creator)
    function mintProfile(string memory metadataURI) external returns (uint256) {
        require(balanceOf(msg.sender) == 0, "Profile already exists");
        uint256 tokenId = tokenCounter;
        _mint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataURI);
        tokenCounter++;
        emit CreatorProfileMinted(msg.sender, tokenId, metadataURI);
        return tokenId;
    }

    // Update NFT metadata (e.g., avatar URI, category) - callable by ReputationManager only
    function updateProfileURI(uint256 tokenId, string memory newURI) external onlyReputationManager {
        _setTokenURI(tokenId, newURI);
    }
}