// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol"; // Import the manager contract

/**
 * @title InfluencerNFT
 * @dev ERC-721 contract for creator brand identity, dynamically linked to a reputation score.
 */
contract InfluencerNFT is ERC721, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    // Address of the deployed ReputationManager contract
    ReputationManager public reputationManager;

    // Mapping from tokenId to the creator's profile data URI
    mapping(uint256 => string) private _tokenURIs;

    // --- Events ---
    event ReputationManagerSet(address indexed managerAddress);

    // Initialize both ERC721 and Ownable base constructors.
    constructor(address _managerAddress) 
        ERC721("Influencer Brand NFT", "IBN") 
        Ownable(msg.sender)
    {
        _setReputationManager(_managerAddress);
    }

    // --- External Functions ---

    /**
     * @dev Sets the address of the ReputationManager contract.
     */
    function setReputationManager(address _managerAddress) external onlyOwner {
        _setReputationManager(_managerAddress);
    }

    /**
     * @dev Mints a new NFT for a creator.
     */
    function mintCreatorNFT(address creatorAddress, string calldata avatarURI) external onlyOwner returns (uint256) {
        uint256 newTokenId = _tokenIdCounter.current();
        _tokenIdCounter.increment();
        // Uses the OpenZeppelin internal _safeMint
        _safeMint(creatorAddress, newTokenId);
        _tokenURIs[newTokenId] = avatarURI;
        return newTokenId;
    }

    /**
     * @dev Overrides the standard ERC-721 tokenURI function.
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        // Using ownerOf(tokenId) for existence check. If the token doesn't exist,
        // ownerOf will revert the transaction with an appropriate message.
        ownerOf(tokenId); 
        
        // If the ownerOf call is successful (token exists), return the URI.
        return _tokenURIs[tokenId];
    }

    /**
     * @dev Retrieves the current influence score for a given creator.
     */
    function getInfluenceScore(address creator) external view returns (uint256) {
        return reputationManager.getScore(creator);
    }

    /**
     * @dev Retrieves the current influence tier for a given creator.
     */
    function getInfluenceTier(address creator) external view returns (string memory) {
        return reputationManager.getTier(creator);
    }

    // --- Internal Functions ---

    /**
     * @dev Internal setter for the ReputationManager address and emits an event.
     */
    function _setReputationManager(address _managerAddress) internal {
        reputationManager = ReputationManager(_managerAddress);
        emit ReputationManagerSet(_managerAddress);
    }
}