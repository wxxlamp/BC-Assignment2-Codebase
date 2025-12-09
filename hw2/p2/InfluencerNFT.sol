// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

import "./ReputationManager.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {

    /**
     * @dev Resolves the supportsInterface conflict when inheriting both ERC721 and ERC721URIStorage.
     */
    function supportsInterface(bytes4 interfaceId) 
        public 
        view 
        override(ERC721, ERC721URIStorage)
        returns (bool) 
    {
        return super.supportsInterface(interfaceId);
    }
    
    // ====================================================
    // STATE VARIABLES
    // ====================================================

    ReputationManager public reputationManager;
    mapping(address => bool) public hasMinted; 

    // ====================================================
    // CONSTRUCTOR
    // ====================================================

    /**
     * @notice Deploys the NFT contract and links it to the ReputationManager.
     * @param _reputationManagerAddress Address of the deployed ReputationManager contract.
     */
    constructor(address _reputationManagerAddress)
        ERC721("Influencer Brand NFT", "INFT")
        Ownable(msg.sender)
    {
        reputationManager = ReputationManager(_reputationManagerAddress);
    }

    // ====================================================
    // CORE FUNCTIONALITY
    // ====================================================

    /**
     * @notice Mints a unique brand NFT for a creator. The creator's address is used as the Token ID.
     * @param _to The address of the creator receiving the NFT.
     * @param _tokenURI The base URI metadata link (e.g., to IPFS).
     */
    function mint(address _to, string memory _tokenURI) public onlyOwner {
        require(!hasMinted[_to], "Influencer already has an NFT.");
        
        uint256 tokenId = uint256(uint160(_to));

        _safeMint(_to, tokenId);
        _setTokenURI(tokenId, _tokenURI);

        hasMinted[_to] = true;
    }

    // ====================================================
    // DYNAMIC METADATA
    // ====================================================

    /**
     * @notice Overrides tokenURI to return a dynamic URI that includes the current influence score and tier.
     * @dev The URI includes query parameters that a dedicated off-chain service can parse to return dynamic JSON metadata.
     */
    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        
        // Fetch the base URI stored by ERC721URIStorage
        string memory baseURI = super.tokenURI(tokenId); 

        // 1. Get creator status from ReputationManager
        address creator = address(uint160(tokenId));
        (uint256 score, string memory tier) = reputationManager.getCreatorStatus(creator);

        // 2. Concatenate dynamic data (score and tier) to the base URI
        return string(abi.encodePacked(baseURI, "?score=", scoreToString(score), "&tier=", tier));
    }

    // Internal helper function to convert uint256 score to string (simplified placeholder)
    function scoreToString(uint256 score) internal pure returns (string memory) {
        if (score == 0) return "0";
        if (score > 10000) return "HighScore";
        return "UnknownScore"; 
    }
}