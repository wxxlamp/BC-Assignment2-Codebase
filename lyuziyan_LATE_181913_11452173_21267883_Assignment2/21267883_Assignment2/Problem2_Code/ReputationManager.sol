// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
 * ReputationManager
 * - 管理创作者影响力分数
 * - 自动根据分数调整等级
 * - 发出事件用于链下分析
 */

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public nftContract;

    mapping(address => uint256) public influenceScores;
    mapping(address => string) public tiers;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string newTier);

    constructor(address _nftAddress) Ownable(msg.sender) {
        nftContract = InfluencerNFT(_nftAddress);
    }

    modifier onlyRegistered(address creator) {
        require(nftContract.creatorToToken(creator) != 0, "Creator not registered");
        _;
    }

    // 管理员或预言机更新创作者的影响力指标
    function updateScore(address creator, uint256 points)
        external
        onlyOwner
        onlyRegistered(creator)
    {
        influenceScores[creator] += points;
        string memory newTier = _computeTier(influenceScores[creator]);
        tiers[creator] = newTier;
        emit InfluenceUpdated(creator, influenceScores[creator], newTier);
    }

    // 基于阈值计算等级
    function _computeTier(uint256 score) internal pure returns (string memory) {
        if (score >= 1000) return "Gold";
        if (score >= 500) return "Silver";
        return "Bronze";
    }

    // 查看创作者的等级
    function getTier(address creator) external view returns (string memory) {
        return tiers[creator];
    }
}