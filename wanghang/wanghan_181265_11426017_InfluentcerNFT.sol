// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    uint256 private _nextTokenId;

    // Creator data storage
    mapping(address => uint256) public influenceScore;
    mapping(address => string) public currentTier;

    // Events
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId, string uri);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string newTier);

    constructor() ERC721("InfluencerNFT", "INFT") Ownable(msg.sender) {}

    // Register creator and mint NFT
    function registerCreator(string calldata uri) external {
        require(balanceOf(msg.sender) == 0, "Already registered");
        uint256 tokenId = ++_nextTokenId;
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, uri);

        influenceScore[msg.sender] = 0;
        currentTier[msg.sender] = "Bronze";
        emit CreatorRegistered(msg.sender, tokenId, uri);
        emit InfluenceUpdated(msg.sender, 0, "Bronze");
    }

    // Update influence score and check tier upgrade
    function updateScore(address creator, uint256 points) external onlyOwner {
        influenceScore[creator] += points;
        uint256 s = influenceScore[creator];

        string memory newTier = "Bronze";
        if (s >= 2000) newTier = "Gold";
        else if (s >= 500) newTier = "Silver";

        if (keccak256(bytes(currentTier[creator])) != keccak256(bytes(newTier))) {
            currentTier[creator] = newTier;
        }
        emit InfluenceUpdated(creator, s, newTier);
    }

    // Dynamic tokenURI with on-chain metadata
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        _requireOwned(tokenId);
        address creator = ownerOf(tokenId);
        string memory baseImageURI = super.tokenURI(tokenId);

        string memory json = string(abi.encodePacked(
            '{"name":"Influencer #', Strings.toString(tokenId), '",',
            '"description":"Dynamic Reputation NFT - Tier changes on-chain",',
            '"image":"', baseImageURI, '",',
            '"attributes":[',
                '{"trait_type":"Tier","value":"', currentTier[creator], '"},',
                '{"trait_type":"Influence Score","value":', Strings.toString(influenceScore[creator]), '}',
            ']}'
        ));

        return string(abi.encodePacked(
            "data:application/json;base64,",
            _base64Encode(bytes(json))
        ));
    }

    // Base64 encoding for metadata
    function _base64Encode(bytes memory data) internal pure returns (string memory) {
        if (data.length == 0) return "";

        string memory table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        bytes memory tableBytes = bytes(table);

        uint256 encodedLen = 4 * ((data.length + 2) / 3);
        string memory result = new string(encodedLen);

        assembly {
            let dataPtr := add(data, 32)
            let resultPtr := add(result, 32)
            let endPtr := add(dataPtr, mload(data))

            for {} lt(dataPtr, endPtr) {} {
                let input := mload(dataPtr)
                dataPtr := add(dataPtr, 3)

                mstore8(resultPtr, mload(add(tableBytes, and(shr(18, input), 0x3F))))
                mstore8(add(resultPtr, 1), mload(add(tableBytes, and(shr(12, input), 0x3F))))
                mstore8(add(resultPtr, 2), mload(add(tableBytes, and(shr(6, input), 0x3F))))
                mstore8(add(resultPtr, 3), mload(add(tableBytes, and(input, 0x3F))))
                resultPtr := add(resultPtr, 4)
            }

            let remainder := mod(mload(data), 3)
            if eq(remainder, 1) {
                mstore8(sub(resultPtr, 2), 0x3d)
                mstore8(sub(resultPtr, 1), 0x3d)
            }
            if eq(remainder, 2) {
                mstore8(sub(resultPtr, 1), 0x3d)
            }
        }
        return result;
    }

    // Required overrides
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}