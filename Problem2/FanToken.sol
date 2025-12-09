// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

// ERC-20粉丝代币：粉丝可消耗代币提升创作者分数，或兑换NFT空投
contract FanToken is ERC20, Ownable {
    ReputationManager public reputationManager;
    uint256 public constant POINTS_PER_TOKEN = 10;  // 1个代币=10点影响力分数

    // 事件：粉丝消耗代币提升创作者分数
    event ScoreBoosted(
        address indexed fan,
        address indexed creator,
        uint256 tokenAmount,
        uint256 pointsAdded,
        uint256 timestamp
    );

    // 构造函数：初始化代币名称、符号，发行100万初始代币给管理员
    constructor(address _reputationManager) ERC20("InfluencerFanToken", "IFT") Ownable(msg.sender) {
        require(_reputationManager != address(0), "Invalid ReputationManager address");
        reputationManager = ReputationManager(_reputationManager);
        _mint(msg.sender, 1_000_000 * 10 ** decimals());  // 100万 * 18位小数
    }

    /**
     * @dev 粉丝消耗代币提升创作者分数
     * @param _creator 目标创作者地址
     * @param _tokenAmount 消耗的代币数量（含18位小数）
     */
    function boostInfluence(address _creator, uint256 _tokenAmount) external nonReentrant {
        require(_creator != address(0), "Invalid creator address");
        require(_tokenAmount > 0, "Token amount must be positive");
        require(balanceOf(msg.sender) >= _tokenAmount, "Insufficient FanToken balance");

        // 计算增加的影响力分数（代币数量 → 分数，忽略小数部分）
        uint256 pointsAdded = (_tokenAmount / (10 ** decimals())) * POINTS_PER_TOKEN;
        require(pointsAdded > 0, "Points added must be positive");

        // 转账代币到合约（锁定，不可赎回）
        _transfer(msg.sender, address(this), _tokenAmount);

        // 调用ReputationManager更新分数（需给合约授权ORACLE_ROLE）
        reputationManager.updateScore(_creator, pointsAdded);

        // 触发事件
        emit ScoreBoosted(msg.sender, _creator, _tokenAmount, pointsAdded, block.timestamp);
    }

    /**
     * @dev 管理员空投代币给粉丝（用于测试/推广）
     */
    function airdrop(address _fan, uint256 _amount) external onlyOwner {
        require(_fan != address(0), "Invalid fan address");
        require(_amount > 0, "Airdrop amount must be positive");
        _mint(_fan, _amount);
    }
}