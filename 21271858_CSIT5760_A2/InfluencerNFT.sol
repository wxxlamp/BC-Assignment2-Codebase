// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    ReputationManager public reputationManager;
    uint256 private _tokenIdCounter;

    // Mapping from token ID to creator address
    mapping(uint256 => address) public creatorOfToken;
    
    // Mapping from creator to token ID
    mapping(address => uint256) public tokenOfCreator;

    event NFTCreated(address indexed creator, uint256 tokenId, string tokenURI);
    event TierUpdated(address indexed creator, string oldTier, string newTier);

    constructor(address _reputationManager) ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {
        reputationManager = ReputationManager(_reputationManager);
    }

    function mintNFT(string memory _tokenURI) external {
        require(tokenOfCreator[msg.sender] == 0, "Creator already has an NFT");
        
        _tokenIdCounter++;
        uint256 newTokenId = _tokenIdCounter;
        
        _safeMint(msg.sender, newTokenId);
        _setTokenURI(newTokenId, _tokenURI);
        
        creatorOfToken[newTokenId] = msg.sender;
        tokenOfCreator[msg.sender] = newTokenId;
        
        // Initialize creator in reputation manager
        reputationManager.initializeCreator(msg.sender);
        
        emit NFTCreated(msg.sender, newTokenId, _tokenURI);
    }

    function getTier(address creator) public view returns (string memory) {
        return reputationManager.getTier(creator);
    }

    function getScore(address creator) public view returns (uint256) {
        return reputationManager.getScore(creator);
    }

    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}