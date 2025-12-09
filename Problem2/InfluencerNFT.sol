// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "./ReputationManager.sol";

// 创作者身份NFT合约（ERC-721）：存储元数据、关联影响力分数
contract InfluencerNFT is ERC721, Ownable, ReentrancyGuard {
    // NFT元数据结构（核心信息上链，详细数据存IPFS）
    struct InfluencerProfile {
        string name;          // 创作者名称
        string category;      // 领域分类（如Tech、Fashion、Gaming）
        string avatarURI;     // IPFS头像元数据URI
        uint256 tokenId;      // 唯一NFT ID
        address creatorAddr;  // 创作者钱包地址
    }

    // 状态变量
    uint256 public nextTokenId;  // 下一个NFT ID（自增）
    ReputationManager public reputationManager;  // 关联声誉管理合约
    mapping(uint256 => InfluencerProfile) public tokenIdToProfile;  // NFT ID → 元数据
    mapping(address => uint256) public creatorToTokenId;  // 创作者地址 → 其NFT ID（一人一号）

    // 事件：创作者注册并铸造NFT
    event InfluencerRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string name,
        string category,
        string avatarURI,
        uint256 timestamp
    );

    // 构造函数：初始化NFT名称、符号，关联声誉管理合约
    constructor(address _reputationManager) ERC721("InfluencerIdentity", "INF") Ownable(msg.sender) {
        require(_reputationManager != address(0), "Invalid ReputationManager address");
        reputationManager = ReputationManager(_reputationManager);
        nextTokenId = 1;  // NFT ID从1开始
    }

    /**
     * @dev 创作者注册并铸造身份NFT（仅未注册者可调用）
     * @param _name 创作者名称
     * @param _category 领域分类
     * @param _avatarURI IPFS头像元数据URI（如ipfs://QmX...）
     */
    function registerInfluencer(string calldata _name, string calldata _category, string calldata _avatarURI) 
        external nonReentrant returns (uint256) 
    {
        require(creatorToTokenId[msg.sender] == 0, "Already registered as influencer");
        require(bytes(_name).length > 0 && bytes(_name).length <= 50, "Invalid name length");
        require(bytes(_category).length > 0 && bytes(_category).length <= 30, "Invalid category length");
        require(bytes(_avatarURI).length > 0 && bytes(_avatarURI).startsWith("ipfs://"), "Invalid IPFS URI");

        // 铸造NFT
        uint256 tokenId = nextTokenId;
        _safeMint(msg.sender, tokenId);

        // 存储元数据
        tokenIdToProfile[tokenId] = InfluencerProfile({
            name: _name,
            category: _category,
            avatarURI: _avatarURI,
            tokenId: tokenId,
            creatorAddr: msg.sender
        });

        // 映射创作者地址到NFT ID
        creatorToTokenId[msg.sender] = tokenId;

        // 初始化影响力分数（0分，青铜等级）
        reputationManager.initializeScore(msg.sender);

        // 触发事件
        emit InfluencerRegistered(msg.sender, tokenId, _name, _category, _avatarURI, block.timestamp);

        unchecked { nextTokenId++; }
        return tokenId;
    }

    /**
     * @dev 重写tokenURI：返回IPFS元数据URI（符合ERC-721标准）
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_exists(tokenId), "NFT does not exist");
        return tokenIdToProfile[tokenId].avatarURI;
    }

    /**
     * @dev 查询创作者的完整信息（NFT元数据+影响力分数+等级）
     */
    function getInfluencerInfo(address _creator) 
        external view returns (
            string memory name,
            string memory category,
            string memory avatarURI,
            uint256 tokenId,
            uint256 influenceScore,
            string memory tier
        ) 
    {
        uint256 tokenId_ = creatorToTokenId[_creator];
        require(tokenId_ != 0, "Influencer not registered");
        InfluencerProfile memory profile = tokenIdToProfile[tokenId_];
        (influenceScore, tier) = reputationManager.getInfluenceInfo(_creator);
        return (
            profile.name,
            profile.category,
            profile.avatarURI,
            tokenId_,
            influenceScore,
            tier
        );
    }
}