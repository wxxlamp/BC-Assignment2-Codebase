// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;
    mapping(address => bool) public approvedOracles;
    mapping(string => uint256) public actionPoints;

    event OracleApproved(address oracle, bool approved);
    event ActionRegistered(string actionType, uint256 points);
    event ScoreUpdated(address indexed creator, string actionType, uint256 pointsAdded);

    // 修复：为 Ownable 传递 initialOwner 参数
    constructor(address _influencerNFTAddress) Ownable(msg.sender) {
        influencerNFT = InfluencerNFT(_influencerNFTAddress);

        // Initialize default action points
        _registerAction("like", 1);
        _registerAction("share", 5);
        _registerAction("donation", 10);
        _registerAction("purchase", 20);
        _registerAction("collaboration", 50);
    }

    // 其他函数保持不变
    function registerAction(string memory actionType, uint256 points) external onlyOwner {
        _registerAction(actionType, points);
    }

    function setOracleApproval(address oracle, bool approved) external onlyOwner {
        approvedOracles[oracle] = approved;
        emit OracleApproved(oracle, approved);
    }

    function recordAction(
        address creator,
        string memory actionType,
        uint256 multiplier
    ) external {
        require(approvedOracles[msg.sender] || msg.sender == owner(), "Not approved");
        require(_actionExists(actionType), "Invalid action type");

        uint256 points = actionPoints[actionType] * multiplier;
        influencerNFT.updateInfluenceScore(creator, points);

        emit ScoreUpdated(creator, actionType, points);
    }

    function _registerAction(string memory actionType, uint256 points) private {
        require(!_actionExists(actionType), "Action already exists");
        actionPoints[actionType] = points;
        emit ActionRegistered(actionType, points);
    }

    function _actionExists(string memory actionType) private view returns (bool) {
        return actionPoints[actionType] > 0;
    }

    function getPointsForAction(string memory actionType)
        external
        view
        returns (uint256)
    {
        return actionPoints[actionType];
    }
}