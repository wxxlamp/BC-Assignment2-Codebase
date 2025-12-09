// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";

/**
 * @title InfluencerNFT
 * @dev An ERC721 NFT representing influencers with custom metadata.
 */
contract InfluencerNFT is ERC721 {
    struct MetaData {
        string name;
        string category;
        string avatar;
        uint256 influenceScore;
        uint256 tier;
    }

    // admin list, only admin can add score and add tier;
    mapping(address => bool) private _isAdmin;

    // Mapping from tokenId => Metadata 
    mapping(uint256 => MetaData) private _users;

    // Event emitted when a new NFT is minted
    event INFTMinted(
        uint256 indexed tokenId,
        address indexed minter,
        string name,
        string category,
        string avatar
    );

    // token counter
    uint256 private _totalSupplyCounter = 0;

    constructor() ERC721("InfluencerNFT", "INFT") { _isAdmin[msg.sender] = true; }

    /**
     * @dev Add admin;
     */
    function addAdmin(address _admin) public {
        require(_isAdmin[msg.sender] == true, "You are not admin");
        _isAdmin[_admin] = true;
    }

    /**
     * @dev Allows anyone to mint a new Influencer NFT with custom metadata.
     */
    function mint(
        string memory name,
        string memory category,
        string memory avatar
    ) external returns (uint256) {
        uint256 tokenId = _totalSupplyCounter + 1; // auto-increment ID

        _safeMint(msg.sender, tokenId);

        _setMetaData(tokenId, name, category, avatar);

        _totalSupplyCounter += 1;

        emit INFTMinted(tokenId, msg.sender, name, category, avatar);

        return tokenId;
    }

    /**
     * @dev Increase score and return updated score.
     */
    function increaseScore(uint256 tokenId, uint256 addedScore) external returns(uint256 score) {
        require(_isAdmin[msg.sender] == true, "You are not admin");
        require(_exists(tokenId), "InfluencerNFT: Token does not exist");
        _users[tokenId].influenceScore += addedScore;
        return _users[tokenId].influenceScore;
    }

    /**
     * @dev Increase tier and return updated tier.
     */
    function increaseTier(uint256 tokenId) external returns(uint256 tier) {
        require(_isAdmin[msg.sender] == true, "You are not admin");
        require(_exists(tokenId), "InfluencerNFT: Token does not exist");
        _users[tokenId].tier += 1;
        return _users[tokenId].tier;
    }

    /**
     * @dev update score.
     */
    function updateScore(uint256 tokenId, uint256 _score) external {
        require(_isAdmin[msg.sender] == true, "You are not admin");
        require(_exists(tokenId), "InfluencerNFT: Token does not exist");
        _users[tokenId].influenceScore = _score;
    }

    /**
     * @dev update tier.
     */
    function updateTier(uint256 tokenId, uint256 _tier) external {
        require(_isAdmin[msg.sender] == true, "You are not admin");
        require(_exists(tokenId), "InfluencerNFT: Token does not exist");
        _users[tokenId].tier = _tier;
    }

    /**
     * @dev Returns the metadata of a NFT by tokenId.
     */
    function getNFTInfo(uint256 tokenId)
        external
        view
        returns (string memory name, string memory category, string memory avatar, uint256 score, uint256 tier)
    {
        require(_exists(tokenId), "InfluencerNFT: Token does not exist");
        MetaData memory data = _users[tokenId];
        return (data.name, data.category, data.avatar, data.influenceScore, data.tier);
    }

    /**
     * @dev Internal helper to store influencer metadata.
     */
    function _setMetaData(
        uint256 tokenId,
        string memory name,
        string memory category,
        string memory avatar
    ) internal {
        _users[tokenId] = MetaData(name, category, avatar, 0, 0);
    }

    /**
     * @dev Helper to check if a token exists (minted and not burned).
     */
    function _exists(uint256 tokenId) internal view returns (bool) {
        return _ownerOf(tokenId) != address(0);
    }

}