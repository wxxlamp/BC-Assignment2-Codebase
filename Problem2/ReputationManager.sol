// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

// 影响力分数阈值（可通过admin调整）
uint256 constant BRONZE_THRESHOLD = 0;
uint256 constant SILVER_THRESHOLD = 1000;
uint256 constant GOLD_THRESHOLD = 5000;

// 声誉管理合约：处理分数更新、等级计算、声誉日志
contract ReputationManager is AccessControl, ReentrancyGuard {
    // 角色定义：只有授权预言机/系统可更新分数
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");

    // 状态变量
    mapping(address => uint256) public creatorScores;  // 创作者地址 → 影响力分数
    mapping(address => bool) public isRegistered;      // 创作者是否已初始化分数

    // 事件：影响力分数更新（含等级变化）
    event InfluenceUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string oldTier,
        string newTier,
        uint256 timestamp
    );

    // 构造函数：部署者获得DEFAULT_ADMIN_ROLE，可授权ORACLE_ROLE
    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    /**
     * @dev 初始化创作者分数（仅InfluencerNFT合约可调用）
     */
    function initializeScore(address _creator) external nonReentrant {
        require(!isRegistered[_creator], "Score already initialized");
        creatorScores[_creator] = 0;
        isRegistered[_creator] = true;
        // 触发初始等级事件（青铜）
        emit InfluenceUpdated(
            _creator,
            0,
            0,
            getTier(0),
            getTier(0),
            block.timestamp
        );
    }

    /**
     * @dev 更新影响力分数（仅授权ORACLE_ROLE可调用）
     * @param _creator 创作者地址
     * @param _points 增加的分数（正数，模拟点赞/分享/捐赠）
     */
    function updateScore(address _creator, uint256 _points) external nonReentrant onlyRole(ORACLE_ROLE) {
        require(isRegistered[_creator], "Creator not registered");
        require(_points > 0, "Points must be positive");

        uint256 oldScore = creatorScores[_creator];
        string memory oldTier = getTier(oldScore);

        // 安全更新分数（unchecked优化gas）
        unchecked {
            creatorScores[_creator] += _points;
        }

        uint256 newScore = creatorScores[_creator];
        string memory newTier = getTier(newScore);

        // 触发分数更新事件（链上声誉日志）
        emit InfluenceUpdated(
            _creator,
            oldScore,
            newScore,
            oldTier,
            newTier,
            block.timestamp
        );
    }

    /**
     * @dev 根据分数计算等级（内部函数）
     */
    function getTier(uint256 _score) public pure returns (string memory) {
        if (_score >= GOLD_THRESHOLD) return "Gold";
        if (_score >= SILVER_THRESHOLD) return "Silver";
        return "Bronze";
    }

    /**
     * @dev 查询创作者的分数和等级
     */
    function getInfluenceInfo(address _creator) external view returns (uint256 score, string memory tier) {
        require(isRegistered[_creator], "Creator not registered");
        score = creatorScores[_creator];
        tier = getTier(score);
    }

    /**
     * @dev 授权ORACLE_ROLE（仅管理员可调用）
     */
    function grantOracleRole(address _oracle) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_oracle != address(0), "Invalid oracle address");
        _grantRole(ORACLE_ROLE, _oracle);
    }
}