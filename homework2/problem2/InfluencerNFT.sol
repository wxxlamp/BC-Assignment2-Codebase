// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://raw.githubusercontent.com/OpenZeppelin/openzeppelin-contracts/v4.9.6/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "https://raw.githubusercontent.com/OpenZeppelin/openzeppelin-contracts/v4.9.6/contracts/access/Ownable.sol";

/**
 * @title InfluencerNFT
 * @dev An ERC-721 NFT representing a creator's digital identity.
 *      Each creator can mint exactly one profile NFT.
 *      Metadata (e.g., name, avatar, category) is stored off-chain via URI (e.g., IPFS).
 *      The NFT serves as a verifiable on-chain identity linked to reputation scores.
 */
contract InfluencerNFT is ERC721URIStorage, Ownable {
    /// @dev Auto-incrementing token ID counter, starting from 1
    uint256 private _tokenIdCounter = 1;

    /// @notice Maps creator address to their unique Profile NFT token ID
    mapping(address => uint256) public creatorToTokenId;

    /**
     * @notice Emitted when a new profile NFT is minted
     * @param creator The address of the creator
     * @param tokenId The assigned NFT token ID
     * @param uri The metadata URI (e.g., IPFS link to JSON)
     */
    event ProfileMinted(address indexed creator, uint256 tokenId, string uri);

    /**
     * @dev Initializes the ERC-721 token with name "InfluencerProfile" and symbol "IFP"
     */
    constructor() ERC721("InfluencerProfile", "IFP") {}

    /**
     * @notice Mints a unique profile NFT for the caller (one per address)
     * @param metadataUri URI pointing to the NFT metadata JSON (e.g., IPFS)
     */
    function mintProfile(string calldata metadataUri) external {
        require(creatorToTokenId[msg.sender] == 0, "Already has profile");
        uint256 tokenId = _tokenIdCounter++;
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataUri);
        creatorToTokenId[msg.sender] = tokenId;
        emit ProfileMinted(msg.sender, tokenId, metadataUri);
    }

    /**
     * @notice Updates the metadata URI of an existing NFT
     * @param tokenId The NFT token ID to update
     * @param newUri The new metadata URI
     * @dev Callable only by the NFT owner or the contract owner
     */
    function updateProfileUri(uint256 tokenId, string calldata newUri) external {
        require(ownerOf(tokenId) == msg.sender || owner() == msg.sender, "Not authorized");
        _setTokenURI(tokenId, newUri);
    }
}