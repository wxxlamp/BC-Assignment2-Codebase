// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    struct Creator {
        string name;
        string category;
        string avatarURI;
        string tier;
    }

    mapping(uint256 => Creator) public creators;
    mapping(address => uint256) public creatorToken;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    constructor() ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {}

    function mint(
        address to,
        uint256 tokenId,
        string memory name,
        string memory category,
        string memory avatarURI,
        string memory tokenURI
    ) public onlyOwner {
        require(creatorToken[to] == 0, "Creator already owns NFT");
        _mint(to, tokenId);
        _setTokenURI(tokenId, tokenURI);

        creators[tokenId] = Creator(name, category, avatarURI, "Bronze");
        creatorToken[to] = tokenId;
    }

    function updateTier(uint256 tokenId, string memory newTier) external onlyOwner {
        creators[tokenId].tier = newTier;
        address creatorAddress = ownerOf(tokenId);
        emit InfluenceUpdated(creatorAddress, 0, newTier);
    }
}
