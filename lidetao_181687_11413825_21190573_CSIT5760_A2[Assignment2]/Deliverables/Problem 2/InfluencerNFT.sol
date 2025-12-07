// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

interface IReputationManager {
    function getScore(address creator) external view returns (uint256);
    function getTier(address creator) external view returns (string memory);
    event InfluenceUpdated(address indexed creator, uint256 addedPoints, uint256 newScore, string newTier);
}

contract InfluencerNFT is ERC721URIStorage, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant RECORDER_ROLE = keccak256("RECORDER_ROLE");

    IReputationManager public immutable reputationManager;
    uint256 private _tokenIdCounter;

    struct CreatorProfile {
        string name;
        string category;
        string baseURI;
    }

    struct ScoreRecord {
        uint256 timestamp;
        uint256 score;
        string tier;
        uint256 blockNumber;
    }

    mapping(address => uint256) public creatorToToken;
    mapping(uint256 => CreatorProfile) public tokenIdToProfile;
    mapping(address => ScoreRecord[]) public scoreHistory;

    event CreatorRegistered(address indexed creator, uint256 tokenId, string name, string category);
    event ScoreHistoryRecorded(address indexed creator, uint256 score, string tier, uint256 timestamp);

    constructor(address _reputationManager) ERC721("Influencer Profile", "INFT") {
        reputationManager = IReputationManager(_reputationManager);
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        _grantRole(RECORDER_ROLE, _reputationManager);
    }

    function registerCreator(
        string calldata name,
        string calldata category,
        string calldata baseURI
    ) external {
        require(creatorToToken[msg.sender] == 0, "Already registered");
        require(bytes(name).length > 0, "Name required");

        uint256 tokenId = ++_tokenIdCounter;
        _safeMint(msg.sender, tokenId);

        tokenIdToProfile[tokenId] = CreatorProfile(name, category, baseURI);
        _setTokenURI(tokenId, baseURI);
        creatorToToken[msg.sender] = tokenId;
        scoreHistory[msg.sender].push(ScoreRecord({
            timestamp: block.timestamp,
            score: 0,
            tier: "Bronze",
            blockNumber: block.number
        }));

        emit CreatorRegistered(msg.sender, tokenId, name, category);
    }

    function recordScoreUpdate(address creator) external onlyRole(RECORDER_ROLE) {
        uint256 currentScore = reputationManager.getScore(creator);
        string memory currentTier = reputationManager.getTier(creator);

        scoreHistory[creator].push(ScoreRecord({
            timestamp: block.timestamp,
            score: currentScore,
            tier: currentTier,
            blockNumber: block.number
        }));

        emit ScoreHistoryRecorded(creator, currentScore, currentTier, block.timestamp);
    }

    function getScoreHistoryLength(address creator) external view returns (uint256) {
        return scoreHistory[creator].length;
    }

    function getScoreHistory(address creator) external view returns (ScoreRecord[] memory) {
        return scoreHistory[creator];
    }

    function getScoreRecordAt(address creator, uint256 index) external view returns (ScoreRecord memory) {
        require(index < scoreHistory[creator].length, "Index out of bounds");
        return scoreHistory[creator][index];
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        address owner = ownerOf(tokenId);
        CreatorProfile memory profile = tokenIdToProfile[tokenId];

        if (bytes(profile.baseURI).length > 0) {
            return string(abi.encodePacked(
                profile.baseURI,
                "?score=", Strings.toString(reputationManager.getScore(owner)),
                "&tier=", reputationManager.getTier(owner),
                "&name=", _urlEncode(profile.name),
                "&category=", _urlEncode(profile.category)
            ));
        }
        return super.tokenURI(tokenId);
    }

    function _urlEncode(string memory str) internal pure returns (string memory) {
        bytes memory b = bytes(str);
        bytes memory result = new bytes(b.length * 3);
        uint256 j = 0;
        for (uint256 i = 0; i < b.length; i++) {
            bytes1 c = b[i];
            if ((c >= "0" && c <= "9") || (c >= "A" && c <= "Z") || (c >= "a" && c <= "z") || c == "-" || c == "_" || c == "." || c == "~") {
                result[j++] = c;
            } else {
                result[j++] = "%";
                result[j++] = _toHexChar(uint8(c) / 16);
                result[j++] = _toHexChar(uint8(c) % 16);
            }
        }
        bytes memory trimmed = new bytes(j);
        for (uint256 i = 0; i < j; i++) trimmed[i] = result[i];
        return string(trimmed);
    }

    function _toHexChar(uint8 d) private pure returns (bytes1) {
        if (d < 10) return bytes1(uint8(bytes1("0")) + d);
        return bytes1(uint8(bytes1("A")) + d - 10);
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721URIStorage, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}