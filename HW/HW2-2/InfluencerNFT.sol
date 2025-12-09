// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title InfluencerNFT
 * @dev 基于ERC-721的创作者NFT合约，包含影响力评分和等级系统
 */
contract InfluencerNFT is ERC721, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds;

    // 影响力等级阈值
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;

    // 等级枚举
    enum InfluenceTier { BRONZE, SILVER, GOLD }

    // 创作者信息结构
    struct CreatorInfo {
        string name;
        string category;
        string avatarURI;
        uint256 influenceScore;
        InfluenceTier tier;
        uint256 createdAt;
    }

    // 事件定义
    event NFTMinted(
        address indexed creator,
        uint256 tokenId,
        string name,
        string category,
        string avatarURI
    );
    
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        InfluenceTier newTier
    );

    // 映射关系
    mapping(uint256 => CreatorInfo) public creatorInfo;
    mapping(address => uint256) public creatorToTokenId;
    mapping(address => bool) public approvedUpdaters;

    modifier onlyApprovedUpdater() {
        require(approvedUpdaters[msg.sender], "Updater not approved");
        _;
    }

    constructor() ERC721("InfluencerNFT", "INF") {
        approvedUpdaters[msg.sender] = true;
    }

    /**
     * @dev 创作者注册并铸造NFT
     */
    function mintCreatorNFT(
        string memory name,
        string memory category,
        string memory avatarURI
    ) external returns (uint256) {
        require(creatorToTokenId[msg.sender] == 0, "Creator has been assigned");

        _tokenIds.increment();
        uint256 newTokenId = _tokenIds.current();

        _mint(msg.sender, newTokenId);

        creatorInfo[newTokenId] = CreatorInfo({
            name: name,
            category: category,
            avatarURI: avatarURI,
            influenceScore: 0,
            tier: InfluenceTier.BRONZE,
            createdAt: block.timestamp
        });

        creatorToTokenId[msg.sender] = newTokenId;

        emit NFTMinted(msg.sender, newTokenId, name, category, avatarURI);
        return newTokenId;
    }

    /**
     * @dev 更新影响力分数（仅限授权调用者）
     */
    function updateInfluenceScore(
        address creator,
        uint256 points
    ) external onlyApprovedUpdater {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator has not been assigned");

        CreatorInfo storage info = creatorInfo[tokenId];
        uint256 newScore = info.influenceScore + points;
        info.influenceScore = newScore;
        
        // 更新等级
        InfluenceTier newTier = _calculateTier(newScore);
        info.tier = newTier;

        emit InfluenceUpdated(creator, newScore, newTier);
    }

    /**
     * @dev 根据分数计算等级
     */
    function _calculateTier(uint256 score) internal pure returns (InfluenceTier) {
        if (score >= GOLD_THRESHOLD) {
            return InfluenceTier.GOLD;
        } else if (score >= SILVER_THRESHOLD) {
            return InfluenceTier.SILVER;
        } else {
            return InfluenceTier.BRONZE;
        }
    }

    /**
     * @dev 获取创作者信息
     */
    function getCreatorInfo(address creator) external view returns (CreatorInfo memory) {
        uint256 tokenId = creatorToTokenId[creator];
        require(tokenId != 0, "Creator has not been assigned");
        return creatorInfo[tokenId];
    }

    /**
     * @dev 添加授权更新者
     */
    function addApprovedUpdater(address updater) external onlyOwner {
        approvedUpdaters[updater] = true;
    }

    /**
     * @dev 移除授权更新者
     */
    function removeApprovedUpdater(address updater) external onlyOwner {
        approvedUpdaters[updater] = false;
    }

    /**
     * @dev 重写tokenURI方法 - 修复：使用_ownerOf替代_exists
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_ownerOf(tokenId) != address(0), "Token not exist");
        return creatorInfo[tokenId].avatarURI;
    }

    /**
     * @dev 检查token是否存在 - 替代方法
     */
    function tokenExists(uint256 tokenId) public view returns (bool) {
        return _ownerOf(tokenId) != address(0);
    }
}