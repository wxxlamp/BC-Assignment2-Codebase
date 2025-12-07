// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

contract SimpleNFT is ERC721URIStorage, Ownable {
    uint256 private _tokenIds;
    ReputationManager public reputationManager;

    // Points awarded to a creator when they mint a new NFT
    uint256 public constant MINT_REWARD_POINTS = 1;

    // NEW: Enforce one profile per address
    mapping(address => bool) public hasProfile;

    event ProfileCreated(address indexed creator, uint256 tokenId, string tokenURI);
    event ReputationManagerUpdated(address indexed newManager);

    constructor(ReputationManager _reputationManager) 
        ERC721("SimpleNFT", "SNFT") 
        Ownable(msg.sender) 
    {
        reputationManager = _reputationManager;
    }

    /**
     * @notice Allows a creator to register themselves by minting a profile NFT.
     * @dev Replaces the previous 'mintNFT' function. Removed onlyOwner so users can self-register.
     * @param tokenURI The metadata URI for the profile NFT (e.g., IPFS link to profile pic/bio).
     */
    function createProfile(string memory tokenURI)
        public
        returns (uint256)
    {
        require(!hasProfile[msg.sender], "Creator already has a profile NFT");

        _tokenIds += 1;
        uint256 newItemId = _tokenIds;

        // Mint to the caller (the creator), not a specified recipient
        _mint(msg.sender, newItemId);
        _setTokenURI(newItemId, tokenURI);
        
        // Mark as registered
        hasProfile[msg.sender] = true;

        // Reward the creator (msg.sender) for registering
        // NOTE: Ensure SimpleNFT address is added to 'authorizedCallers' in ReputationManager
        reputationManager.updateScore(msg.sender, MINT_REWARD_POINTS);

        emit ProfileCreated(msg.sender, newItemId, tokenURI);

        return newItemId;
    }

    function setReputationManager(ReputationManager _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
        emit ReputationManagerUpdated(address(_reputationManager));
    }
}
