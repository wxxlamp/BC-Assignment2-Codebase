// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds;
    
    address public reputationManager;
    
    struct CreatorProfile {
        address creator;
        string handle;
        string category;
        uint256 mintTime;
        uint256 currentScore;
        string currentTier;
        bool isActive;
    }
    
    mapping(uint256 => CreatorProfile) public profiles;
    mapping(address => uint256) public creatorToTokenId;
    mapping(string => bool) public usedHandles;
    
    event ProfileCreated(uint256 tokenId, address creator, string handle, string category);
    event ProfileUpdated(uint256 tokenId, string newHandle, string newCategory);
    event ScoreRefreshed(uint256 tokenId, uint256 newScore, string newTier);
    
    constructor(address _repManager) ERC721("InfluencerBadge", "INFL") Ownable(msg.sender) {
        reputationManager = _repManager;
    }
    
    function createProfile(
        string calldata handle,
        string calldata category,
        string calldata metadataURI
    ) external returns (uint256) {
        require(bytes(handle).length >= 3, "Handle too short");
        require(!usedHandles[handle], "Handle already taken");
        require(creatorToTokenId[msg.sender] == 0, "Already has profile");
        
        _tokenIds.increment();
        uint256 newTokenId = _tokenIds.current();
        
        _safeMint(msg.sender, newTokenId);
        _setTokenURI(newTokenId, metadataURI);
        
        profiles[newTokenId] = CreatorProfile({
            creator: msg.sender,
            handle: handle,
            category: category,
            mintTime: block.timestamp,
            currentScore: 0,
            currentTier: "Newcomer",
            isActive: true
        });
        
        creatorToTokenId[msg.sender] = newTokenId;
        usedHandles[handle] = true;
        
        emit ProfileCreated(newTokenId, msg.sender, handle, category);
        return newTokenId;
    }
    
    function refreshScore(uint256 tokenId) external {
        require(_ownerOf(tokenId) != address(0), "Token doesn't exist");
        require(_ownerOf(tokenId) == msg.sender || msg.sender == owner(), "Not authorized");
        
        (bool success, ) = reputationManager.call(
            abi.encodeWithSignature("getCreatorStats(address)", profiles[tokenId].creator)
        );
        
        if (success) {
            profiles[tokenId].currentScore += 1;
            emit ScoreRefreshed(tokenId, profiles[tokenId].currentScore, profiles[tokenId].currentTier);
        }
    }
    
    function updateProfile(uint256 tokenId, string calldata newHandle, string calldata newCategory) external {
        require(_ownerOf(tokenId) == msg.sender, "Not token owner");
        require(_ownerOf(tokenId) != address(0), "Token doesn't exist");
        
        if (keccak256(bytes(newHandle)) != keccak256(bytes(profiles[tokenId].handle))) {
            require(!usedHandles[newHandle], "Handle already taken");
            usedHandles[profiles[tokenId].handle] = false;
            usedHandles[newHandle] = true;
            profiles[tokenId].handle = newHandle;
        }
        
        if (bytes(newCategory).length > 0) {
            profiles[tokenId].category = newCategory;
        }
        
        emit ProfileUpdated(tokenId, newHandle, newCategory);
    }
    
    function getProfileByAddress(address creator) external view returns (CreatorProfile memory) {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "No profile found");
        return profiles[tokenId];
    }
    
    function getAllProfiles(uint256 start, uint256 limit) external view returns (CreatorProfile[] memory) {
        uint256 total = _tokenIds.current();
        if (start >= total) return new CreatorProfile[](0);
        
        uint256 end = start + limit;
        if (end > total) end = total;
        
        CreatorProfile[] memory result = new CreatorProfile[](end - start);
        for(uint256 i = start; i < end; i++) {
            uint256 tokenId = i + 1;
            if (_ownerOf(tokenId) != address(0)) {
                result[i - start] = profiles[tokenId];
            }
        }
        return result;
    }
    
    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        require(_ownerOf(tokenId) != address(0), "Token doesn't exist");
        return super.tokenURI(tokenId);
    }
    
    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
    
    function getTokenOwner(uint256 tokenId) public view returns (address) {
        return _ownerOf(tokenId);
    }
}