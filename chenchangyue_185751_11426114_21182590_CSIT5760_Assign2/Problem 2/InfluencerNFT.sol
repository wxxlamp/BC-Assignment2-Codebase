// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Base64.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

interface IReputationManager {
    function getScore(address creator) external view returns (uint256);
}

contract InfluencerNFT is ERC721URIStorage, Ownable {
    uint256 private _nextTokenId;
    mapping(address => uint256) private _creatorToTokenId;
    mapping(uint256 => string) public creatorNames;
    mapping(uint256 => string) public creatorCategories;
    mapping(uint256 => string) public avatarURIs;

    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 0;
    uint256 public constant SILVER_THRESHOLD = 100;
    uint256 public constant GOLD_THRESHOLD = 500;

    address public reputationManagerAddress;

    event NFTMinted(address indexed creator, uint256 tokenId, string uri);

    constructor() ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {}

    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManagerAddress = _reputationManager;
    }

    function mintNFT(string memory name, string memory category, string memory avatarURI) public {
        require(_creatorToTokenId[msg.sender] == 0, "Creator already has an NFT");

        _nextTokenId++;
        uint256 tokenId = _nextTokenId;
        _safeMint(msg.sender, tokenId);
        _creatorToTokenId[msg.sender] = tokenId;

        creatorNames[tokenId] = name;
        creatorCategories[tokenId] = category;
        avatarURIs[tokenId] = avatarURI;

        emit NFTMinted(msg.sender, tokenId, avatarURI);
    }

    function getTokenId(address creator) public view returns (uint256) {
        return _creatorToTokenId[creator];
    }

    function computeTier(uint256 score) public pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    function tokenURI(uint256 tokenId) public view virtual override returns (string memory) {
        address owner = ownerOf(tokenId); // This reverts if token does not exist, enforcing existence check

        uint256 score = IReputationManager(reputationManagerAddress).getScore(owner);
        string memory tier = computeTier(score);

        string memory json = string(abi.encodePacked(
            '{"name": "', creatorNames[tokenId], '", ',
            '"description": "Profile NFT for creator in category ', creatorCategories[tokenId], '", ',
            '"image": "', avatarURIs[tokenId], '", ',
            '"attributes": [',
                '{"trait_type": "Category", "value": "', creatorCategories[tokenId], '"}, ',
                '{"trait_type": "Score", "value": ', Strings.toString(score), '}, ',
                '{"trait_type": "Tier", "value": "', tier, '"}',
            ']}'
        ));

        string memory base64Json = Base64.encode(bytes(json));
        return string(abi.encodePacked("data:application/json;base64,", base64Json));
    }
}