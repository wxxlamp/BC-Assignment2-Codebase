// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

contract InfluencerNFT is ERC721, ERC721URIStorage, ERC721Enumerable, Ownable {
    using Strings for uint256;
    
    struct CreatorProfile {
        string name;
        string category;
        string avatarURI;
        string bannerURI;
        string bio;
        uint256 createdAt;
        bool isTransferable;
    }
    
    string[] public categories;
    
    uint256 private _tokenIdCounter;
    mapping(uint256 => CreatorProfile) public creatorProfiles;
    mapping(address => uint256) public creatorToTokenId;
    mapping(address => bool) public hasMinted;
    address public reputationManager;
    string public baseMetadataURI;
    uint256 public mintingFee;
    bool public soulboundMode;
    
    event CreatorProfileMinted(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        uint256 timestamp
    );
    
    event ProfileUpdated(
        address indexed creator,
        uint256 indexed tokenId,
        string field,
        string newValue
    );
    
    event ReputationManagerSet(address indexed manager);
    event MintingFeeUpdated(uint256 oldFee, uint256 newFee);
    
    error AlreadyMinted();
    error InvalidAddress();
    error InvalidCategory();
    error InsufficientPayment();
    error TransferNotAllowed();
    error NotTokenOwner();
    error ReputationManagerNotSet();
    error EmptyName();
    
    constructor(
        address initialOwner,
        string memory _baseMetadataURI,
        uint256 _mintingFee,
        bool _soulboundMode
    ) ERC721("Influencer Profile", "INFP") Ownable(initialOwner) {
        if (initialOwner == address(0)) revert InvalidAddress();
        
        baseMetadataURI = _baseMetadataURI;
        mintingFee = _mintingFee;
        soulboundMode = _soulboundMode;
        
        categories.push("Gaming");
        categories.push("Fashion");
        categories.push("Tech");
        categories.push("Music");
        categories.push("Art");
        categories.push("Sports");
        categories.push("Lifestyle");
        categories.push("Education");
        categories.push("Comedy");
        categories.push("Other");
    }
    
    function setReputationManager(address _reputationManager) external onlyOwner {
        if (_reputationManager == address(0)) revert InvalidAddress();
        reputationManager = _reputationManager;
        emit ReputationManagerSet(_reputationManager);
    }
    
    function mintCreatorProfile(
        string calldata name,
        string calldata category,
        string calldata avatarURI,
        string calldata bannerURI,
        string calldata bio
    ) external payable returns (uint256 tokenId) {
        if (reputationManager == address(0)) revert ReputationManagerNotSet();
        if (hasMinted[msg.sender]) revert AlreadyMinted();
        if (bytes(name).length == 0) revert EmptyName();
        if (!_isValidCategory(category)) revert InvalidCategory();
        if (msg.value < mintingFee) revert InsufficientPayment();
        
        _tokenIdCounter++;
        tokenId = _tokenIdCounter;
        
        creatorProfiles[tokenId] = CreatorProfile({
            name: name,
            category: category,
            avatarURI: avatarURI,
            bannerURI: bannerURI,
            bio: bio,
            createdAt: block.timestamp,
            isTransferable: !soulboundMode
        });
        
        creatorToTokenId[msg.sender] = tokenId;
        hasMinted[msg.sender] = true;
        
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, _generateTokenURI(tokenId));
        
        IReputationManager(reputationManager).registerCreator(msg.sender);
        
        emit CreatorProfileMinted(msg.sender, tokenId, name, category, block.timestamp);
        
        if (msg.value > mintingFee) {
            (bool success, ) = payable(msg.sender).call{value: msg.value - mintingFee}("");
            require(success, "Refund failed");
        }
        
        return tokenId;
    }
    
    function updateName(string calldata newName) external {
        if (bytes(newName).length == 0) revert EmptyName();
        uint256 tokenId = creatorToTokenId[msg.sender];
        if (tokenId == 0 || ownerOf(tokenId) != msg.sender) revert NotTokenOwner();
        
        creatorProfiles[tokenId].name = newName;
        _setTokenURI(tokenId, _generateTokenURI(tokenId));
        
        emit ProfileUpdated(msg.sender, tokenId, "name", newName);
    }
    
    function updateAvatarURI(string calldata newAvatarURI) external {
        uint256 tokenId = creatorToTokenId[msg.sender];
        if (tokenId == 0 || ownerOf(tokenId) != msg.sender) revert NotTokenOwner();
        
        creatorProfiles[tokenId].avatarURI = newAvatarURI;
        _setTokenURI(tokenId, _generateTokenURI(tokenId));
        
        emit ProfileUpdated(msg.sender, tokenId, "avatarURI", newAvatarURI);
    }
    
    function updateBannerURI(string calldata newBannerURI) external {
        uint256 tokenId = creatorToTokenId[msg.sender];
        if (tokenId == 0 || ownerOf(tokenId) != msg.sender) revert NotTokenOwner();
        
        creatorProfiles[tokenId].bannerURI = newBannerURI;
        _setTokenURI(tokenId, _generateTokenURI(tokenId));
        
        emit ProfileUpdated(msg.sender, tokenId, "bannerURI", newBannerURI);
    }
    
    function updateBio(string calldata newBio) external {
        uint256 tokenId = creatorToTokenId[msg.sender];
        if (tokenId == 0 || ownerOf(tokenId) != msg.sender) revert NotTokenOwner();
        
        creatorProfiles[tokenId].bio = newBio;
        _setTokenURI(tokenId, _generateTokenURI(tokenId));
        
        emit ProfileUpdated(msg.sender, tokenId, "bio", newBio);
    }
    
    function updateCategory(string calldata newCategory) external {
        if (!_isValidCategory(newCategory)) revert InvalidCategory();
        uint256 tokenId = creatorToTokenId[msg.sender];
        if (tokenId == 0 || ownerOf(tokenId) != msg.sender) revert NotTokenOwner();
        
        creatorProfiles[tokenId].category = newCategory;
        _setTokenURI(tokenId, _generateTokenURI(tokenId));
        
        emit ProfileUpdated(msg.sender, tokenId, "category", newCategory);
    }
    
    function addCategory(string calldata newCategory) external onlyOwner {
        categories.push(newCategory);
    }
    
    function setMintingFee(uint256 newFee) external onlyOwner {
        uint256 oldFee = mintingFee;
        mintingFee = newFee;
        emit MintingFeeUpdated(oldFee, newFee);
    }
    
    function setBaseMetadataURI(string calldata newBaseURI) external onlyOwner {
        baseMetadataURI = newBaseURI;
    }
    
    function withdrawFees() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No fees to withdraw");
        
        (bool success, ) = payable(owner()).call{value: balance}("");
        require(success, "Withdrawal failed");
    }
    
    function getCreatorProfile(
        address creator
    ) external view returns (CreatorProfile memory profile) {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator not found");
        return creatorProfiles[tokenId];
    }
    
    function getProfileByTokenId(
        uint256 tokenId
    ) external view returns (CreatorProfile memory profile) {
        require(tokenId > 0 && tokenId <= _tokenIdCounter, "Invalid token ID");
        return creatorProfiles[tokenId];
    }
    
    function totalCreators() external view returns (uint256 count) {
        return _tokenIdCounter;
    }
    
    function getCategories() external view returns (string[] memory) {
        return categories;
    }
    
    function isValidCategory(string calldata category) external view returns (bool isValid) {
        return _isValidCategory(category);
    }
    
    function getCreatorTier(address creator) external view returns (string memory tier) {
        if (reputationManager == address(0)) return "Unknown";
        return IReputationManager(reputationManager).getCreatorTierString(creator);
    }
    
    function getCreatorScore(address creator) external view returns (uint256 score) {
        if (reputationManager == address(0)) return 0;
        (uint256 totalScore,,,,, ) = IReputationManager(reputationManager).creatorReputations(creator);
        return totalScore;
    }
    
    function _isValidCategory(string memory category) internal view returns (bool) {
        for (uint256 i = 0; i < categories.length; i++) {
            if (keccak256(bytes(categories[i])) == keccak256(bytes(category))) {
                return true;
            }
        }
        return false;
    }
    
    function _generateTokenURI(uint256 tokenId) internal view returns (string memory) {
        return string(abi.encodePacked(baseMetadataURI, tokenId.toString(), ".json"));
    }
    
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override(ERC721, ERC721Enumerable) returns (address) {
        address from = _ownerOf(tokenId);
        
        if (from != address(0) && to != address(0)) {
            if (soulboundMode || !creatorProfiles[tokenId].isTransferable) {
                revert TransferNotAllowed();
            }
        }
        
        return super._update(to, tokenId, auth);
    }
    
    function _increaseBalance(
        address account,
        uint128 value
    ) internal override(ERC721, ERC721Enumerable) {
        super._increaseBalance(account, value);
    }
    
    function tokenURI(
        uint256 tokenId
    ) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }
    
    function supportsInterface(
        bytes4 interfaceId
    ) public view override(ERC721, ERC721URIStorage, ERC721Enumerable) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}

interface IReputationManager {
    function registerCreator(address creator) external;
    function getCreatorTierString(address creator) external view returns (string memory);
    function creatorReputations(address creator) external view returns (
        uint256 totalScore,
        uint256 lifetimeEarnings,
        uint256 lastUpdateBlock,
        uint256 actionCount,
        uint8 currentTier,
        bool isRegistered
    );
}
