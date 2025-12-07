// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    mapping(address => uint256) public creatorToTokenId;

    event ProfileCreated(address indexed creator, uint256 tokenId, string metadataURI);

    constructor() ERC721("Influencer Identity", "INF") {}

    function mintProfile(string memory metadataURI) external {
        require(creatorToTokenId[msg.sender] == 0, "Profile already exists");

        uint256 newTokenId = _tokenIdCounter.current();
        _tokenIdCounter.increment();

        _safeMint(msg.sender, newTokenId);
        _setTokenURI(newTokenId, metadataURI);
        creatorToTokenId[msg.sender] = newTokenId;

        emit ProfileCreated(msg.sender, newTokenId, metadataURI);
    }

    function hasProfile(address creator) external view returns (bool) {
        return creatorToTokenId[creator] != 0;
    }

    /**
     * @dev Only override _burn if you use ERC721URIStorage.
     *      In OpenZeppelin 4.9+, this is sufficient.
     */
    function _burn(uint256 tokenId) internal override(ERC721URIStorage) {
        super._burn(tokenId);
    }
}