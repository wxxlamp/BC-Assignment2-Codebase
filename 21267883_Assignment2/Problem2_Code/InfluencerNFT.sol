// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
 * InfluencerNFT
 * 每个创作者可铸造一个代表其品牌身份的 NFT。
 * NFT 存储元数据 (如名字、分类、头像 URI)。
 * 逻辑尽量简洁，仅保存 URI 以降低 gas 消耗。
 */

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {
    uint256 public tokenCounter;
    mapping(address => uint256) public creatorToToken;

    event CreatorRegistered(address indexed creator, uint256 tokenId, string uri);

    constructor() ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {
        tokenCounter = 1;
    }

    // 创作者注册并铸造一个唯一NFT
    function registerCreator(string memory metadataURI) external {
        require(creatorToToken[msg.sender] == 0, "Already registered");
        uint256 newTokenId = tokenCounter;
        _safeMint(msg.sender, newTokenId);
        _setTokenURI(newTokenId, metadataURI);
        creatorToToken[msg.sender] = newTokenId;
        tokenCounter++;
        emit CreatorRegistered(msg.sender, newTokenId, metadataURI);
    }
}