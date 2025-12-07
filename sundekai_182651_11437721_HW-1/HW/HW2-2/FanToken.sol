// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev 粉丝代币ERC-20实现，用于提升创作者影响力
 */
contract FanToken is ERC20, Ownable {
    uint256 public constant INITIAL_SUPPLY = 1000000 * 10**18;
    uint256 public constant TOKENS_PER_BOOST = 10 * 10**18;

    // 关联的声誉管理器
    address public reputationManager;

    event InfluenceBoosted(
        address indexed creator,
        address indexed fan,
        uint256 tokensSpent
    );

    event AirdropClaimed(
        address indexed creator,
        address indexed fan,
        uint256 tokensReceived
    );

    constructor() ERC20("FanToken", "FAN") {
        _mint(msg.sender, INITIAL_SUPPLY);
    }

    /**
     * @dev 设置声誉管理器地址
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
    }

    /**
     * @dev 粉丝消耗代币提升创作者影响力
     */
    function boostInfluence(address creator, uint256 boostCount) external {
        require(boostCount > 0, "Boost count must be positive");
        require(reputationManager != address(0), "Reputation manager not set");

        uint256 tokensToSpend = boostCount * TOKENS_PER_BOOST;
        require(balanceOf(msg.sender) >= tokensToSpend, "Insufficient tokens");

        _burn(msg.sender, tokensToSpend);

        // 每个boost增加50影响力分数
        uint256 influencePoints = boostCount * 50;
        (bool success, ) = reputationManager.call(
            abi.encodeWithSignature(
                "recordInteraction(address,string)",
                creator,
                "boost"
            )
        );
        require(success, "Boost failed");

        emit InfluenceBoosted(creator, msg.sender, tokensToSpend);
    }

    /**
     * @dev 创作者向粉丝空投代币
     */
    function airdropToFans(
        address[] memory fans,
        uint256[] memory amounts
    ) external {
        require(fans.length == amounts.length, "Arrays length mismatch");

        for (uint256 i = 0; i < fans.length; i++) {
            _transfer(msg.sender, fans[i], amounts[i]);
            emit AirdropClaimed(msg.sender, fans[i], amounts[i]);
        }
    }
}