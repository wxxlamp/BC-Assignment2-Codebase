// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ReputationManager - maintains influence scores, tiers, and logs reputation events
/// @notice Responsible for reliable influence score updates (restricted to oracles or admins),
///         tier computation, and emitting immutable logs for off-chain analytics.
/// @dev Uses AccessControl to restrict updateScore; integrates optional FanToken to accept boosts.

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract ReputationManager is AccessControl {
    using SafeERC20 for IERC20;

    /// roles
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");
    bytes32 public constant ADMIN_ROLE  = keccak256("ADMIN_ROLE");

    /// mapping of creator address => influence score (uint256)
    mapping(address => uint256) public influenceScore;

    /// optional: map creator => cached tier (enum stored as uint8 to save gas)
    mapping(address => uint8) public cachedTier;

    /// FanToken (optional). If set, fans can call boostWithToken to increase creators' score by spending tokens.
    IERC20 public fanToken;
    /// address where spent tokens are collected (treasury)
    address public treasury;
    /// conversion rate: 1 token => pointsPerToken influence points
    uint256 public pointsPerToken = 10;

    /// Tier thresholds (configurable by ADMIN_ROLE)
    uint256 public bronzeThreshold = 1000;
    uint256 public silverThreshold = 10_000;
    uint256 public goldThreshold   = 100_000;

    /// immutable log event for off-chain analytics
    event InfluenceUpdated(address indexed creator, address indexed triggeredBy, uint256 newScore, string tier, uint256 delta);
    event FanTokenSet(address token, address treasury, uint256 pointsPerToken);
    event TierThresholdsUpdated(uint256 bronze, uint256 silver, uint256 gold);
    event PointsPerTokenUpdated(uint256 newRate);

    constructor(address admin) {
        require(admin != address(0), "admin-zero");
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(ADMIN_ROLE, admin);
        _grantRole(ORACLE_ROLE, admin);
    }


    function updateScore(address creator, uint256 points) external onlyRole(ORACLE_ROLE) {
        require(creator != address(0), "creator-zero");
        if (points == 0) {
            // still emit with zero delta? we'll skip to save gas
            return;
        }
        uint256 before = influenceScore[creator];
        uint256 afterUpdate = before + points;
        influenceScore[creator] = afterUpdate;

        // compute and cache tier
        string memory tier = _computeTierString(afterUpdate);
        cachedTier[creator] = _tierEnum(afterUpdate);

        emit InfluenceUpdated(creator, msg.sender, afterUpdate, tier, points);
    }

   
    function boostWithToken(address creator, uint256 tokenAmount) external {
        require(address(fanToken) != address(0), "fanToken-not-set");
        require(tokenAmount > 0, "tokenAmount-zero");
        // transfer tokens from the fan to treasury
        fanToken.safeTransferFrom(msg.sender, treasury, tokenAmount);

        uint256 points = tokenAmount * pointsPerToken;

        uint256 before = influenceScore[creator];
        uint256 afterUpdate = before + points;
        influenceScore[creator] = afterUpdate;
        cachedTier[creator] = _tierEnum(afterUpdate);

        emit InfluenceUpdated(creator, msg.sender, afterUpdate, _computeTierString(afterUpdate), points);
    }

   

    function setFanToken(address token, address _treasury, uint256 _pointsPerToken) external onlyRole(ADMIN_ROLE) {
        require(token != address(0) && _treasury != address(0), "zero-addr");
        fanToken = IERC20(token);
        treasury = _treasury;
        pointsPerToken = _pointsPerToken;
        emit FanTokenSet(token, _treasury, _pointsPerToken);
    }

    function setTierThresholds(uint256 bronze, uint256 silver, uint256 gold) external onlyRole(ADMIN_ROLE) {
        require(bronze < silver && silver < gold, "invalid-order");
        bronzeThreshold = bronze;
        silverThreshold = silver;
        goldThreshold = gold;
        emit TierThresholdsUpdated(bronze, silver, gold);
    }

    function setPointsPerToken(uint256 _pointsPerToken) external onlyRole(ADMIN_ROLE) {
        pointsPerToken = _pointsPerToken;
        emit PointsPerTokenUpdated(_pointsPerToken);
    }

   

    ///  returns the current tier as a string for a creator
    function getTier(address creator) external view returns (string memory) {
        return _computeTierString(influenceScore[creator]);
    }

    /// compute tier enum (0 = None, 1 = Bronze, 2 = Silver, 3 = Gold)
    function _tierEnum(uint256 score) internal view returns (uint8) {
        if (score >= goldThreshold) return 3;
        if (score >= silverThreshold) return 2;
        if (score >= bronzeThreshold) return 1;
        return 0;
    }

    ///  compute human-readable tier string
    function _computeTierString(uint256 score) internal view returns (string memory) {
        uint8 t = _tierEnum(score);
        if (t == 3) return "Gold";
        if (t == 2) return "Silver";
        if (t == 1) return "Bronze";
        return "None";
    }
}
