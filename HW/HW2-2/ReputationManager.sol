// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./InfluencerNFT.sol";

/**
 * @title ReputationManager
 * @dev 处理影响力分数更新和等级晋升管理
 */
contract ReputationManager {
    InfluencerNFT public influencerNFT;

    // 互动类型和对应的分数
    mapping(string => uint256) public actionPoints;

    // 事件
    event InfluenceAction(
        address indexed creator,
        string actionType,
        uint256 points,
        address initiatedBy
    );

    constructor(address _influencerNFTAddress) {
        influencerNFT = InfluencerNFT(_influencerNFTAddress);
        
        // 初始化互动分数
        actionPoints["like"] = 1;
        actionPoints["share"] = 3;
        actionPoints["donation"] = 5;
        actionPoints["purchase"] = 10;
    }

    /**
     * @dev 记录社交互动
     */
    function recordInteraction(
        address creator,
        string memory actionType
    ) external {
        uint256 points = actionPoints[actionType];
        require(points > 0, "Invalid action type");

        influencerNFT.updateInfluenceScore(creator, points);
        
        emit InfluenceAction(creator, actionType, points, msg.sender);
    }

    /**
     * @dev 记录粉丝打赏（带金额）
     */
    function recordDonation(
        address creator,
        uint256 amount
    ) external {
        // 每0.01 ETH = 5分，线性增长
        uint256 points = (amount / 0.01 ether) * actionPoints["donation"];
        require(points > 0, "Donation amount too small");

        influencerNFT.updateInfluenceScore(creator, points);
        
        emit InfluenceAction(creator, "donation", points, msg.sender);
    }

    /**
     * @dev 批量更新分数（系统调用）
     */
    function batchUpdateScores(
        address[] memory creators,
        uint256[] memory points
    ) external {
        require(creators.length == points.length, "Arrays length mismatch");
        
        for (uint256 i = 0; i < creators.length; i++) {
            influencerNFT.updateInfluenceScore(creators[i], points[i]);
        }
    }

    /**
     * @dev 设置互动分数
     */
    function setActionPoints(string memory actionType, uint256 points) external {
        actionPoints[actionType] = points;
    }
}