// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

contract InfluencerNFT is ERC721, Ownable {
    using Counters for Counters.Counter;
    
    Counters.Counter private _tokenIdCounter;
    ReputationManager public reputationManager;
    
    // Creator profile data structure
    struct CreatorProfile {
        string creatorName;
        string category;
        string metadataURI;
        uint256 mintedAt;
    }
    

    mapping(uint256 => CreatorProfile) public creatorProfiles;
    mapping(address => uint256) public creatorToTokenId;
    

    event CreatorRegistered(
        address indexed creator,
        uint256 tokenId,
        string creatorName,
        string category,
        string metadataURI
    );

 
    constructor(
        address _reputationManager,
        address initialOwner
    ) ERC721("InfluencerNFT", "INF") Ownable(initialOwner) {
        reputationManager = ReputationManager(_reputationManager);
    }

    // Register creator and mint NFT

    function registerCreator(
        string memory creatorName,
        string memory category,
        string memory metadataURI
    ) external returns (uint256) {
        require(creatorToTokenId[msg.sender] == 0, "Creator already registered");
        require(bytes(creatorName).length > 0, "Name cannot be empty");
        require(bytes(metadataURI).length > 0, "Metadata URI cannot be empty");
        
        _tokenIdCounter.increment();
        uint256 newTokenId = _tokenIdCounter.current();
        
        // Mint NFT to creator
        _safeMint(msg.sender, newTokenId);
        
        // Store creator profile
        creatorProfiles[newTokenId] = CreatorProfile({
            creatorName: creatorName,
            category: category,
            metadataURI: metadataURI,
            mintedAt: block.timestamp
        });
        
        creatorToTokenId[msg.sender] = newTokenId;
        
        // Give initial reputation points
        reputationManager.updateScore(msg.sender, 10);
        
        emit CreatorRegistered(
            msg.sender,
            newTokenId,
            creatorName,
            category,
            metadataURI
        );
        
        return newTokenId;
    }

    // Get token URI for OpenSea display

    function tokenURI(uint256 tokenId) 
        public 
        view 
        virtual 
        override 
        returns (string memory) 
    {
        require(_existsToken(tokenId), "Token does not exist");
        return creatorProfiles[tokenId].metadataURI;
    }

    // Check if token exists

    function _existsToken(uint256 tokenId) internal view returns (bool) {
        return bytes(creatorProfiles[tokenId].creatorName).length > 0;
    }

    // Get creator's current tier

    function getCreatorTier(address creator) external view returns (string memory) {
        return reputationManager.getTierName(creator);
    }

    // @dev Get creator's reputation score

    function getCreatorScore(address creator) external view returns (uint256) {
        return reputationManager.getScore(creator);
    }

    // Get token ID 
    function getTokenIdByCreator(address creator) external view returns (uint256) {
        return creatorToTokenId[creator];
    }

    // Get creator profile by token ID
    function getCreatorProfile(uint256 tokenId) 
        external 
        view 
        returns (CreatorProfile memory) 
    {
        require(_existsToken(tokenId), "Token does not exist");
        return creatorProfiles[tokenId];
    }

    // Check if address is registered as creator

    function isCreatorRegistered(address creator) external view returns (bool) {
        return creatorToTokenId[creator] != 0;
    }

    // Simulate social interaction for testing

    function simulateSocialInteraction(address creator, uint256 points) external {
        require(creatorToTokenId[creator] != 0, "Creator not registered");
        require(points > 0 && points <= 50, "Invalid points amount");
        
        reputationManager.updateScore(creator, points);
    }
}