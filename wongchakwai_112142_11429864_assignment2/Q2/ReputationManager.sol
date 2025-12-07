// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./FanToken.sol";

enum Tier {
    Bronze,
    Silver,
    Gold
}

/**
 * @title ReputationManager
 * @dev Tracks influence scores for creator addresses and computes tiers.
 * Emits `InfluenceUpdated` events for off-chain analytics.
 */
contract ReputationManager is Ownable, ReentrancyGuard {
    mapping(address => uint256) public reputations;
    mapping(address => Tier) public tiers;
    mapping(address => bool) public oracles;
    // Only this approved FanToken contract may be used to boost scores
    address public approvedFanToken;

    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        Tier tier,
        string tierName
    );
    event OracleApproved(address indexed oracle, bool approved);
    event FanTokenApproved(address indexed token);
    event Boosted(
        address indexed fan,
        address indexed creator,
        uint256 tokenAmount,
        uint256 points
    );
    event TokensWithdrawn(
        address indexed token,
        address indexed to,
        uint256 amount
    );

    constructor() Ownable(msg.sender) {}

    /**
     * @dev Owner sets the approved FanToken contract address that can be used in `boostWithToken`.
     */
    function setApprovedFanToken(address token) external onlyOwner {
        require(token != address(0), "ReputationManager: zero token");
        approvedFanToken = token;
        emit FanTokenApproved(token);
    }

    modifier onlyOracle() {
        require(
            oracles[msg.sender] || msg.sender == owner(),
            "ReputationManager: caller not oracle"
        );
        _;
    }

    /**
     * @dev Owner can approve external oracle addresses that are allowed to call `updateScore`.
     */
    function setOracle(address oracle, bool approved) external onlyOwner {
        oracles[oracle] = approved;
        emit OracleApproved(oracle, approved);
    }

    /**
     * @dev Update a creator's score. Restricted to approved oracles or owner.
     * Emits `InfluenceUpdated` with the new tier.
     */
    function updateScore(address creator, uint256 points) external onlyOracle {
        _addScore(creator, points);
    }

    /**
     * @dev Internal helper that adds points and recomputes tier.
     */
    function _addScore(address creator, uint256 points) internal {
        reputations[creator] += points;
        Tier newTier = _computeTier(reputations[creator]);
        tiers[creator] = newTier;
        emit InfluenceUpdated(
            creator,
            reputations[creator],
            newTier,
            _tierName(newTier)
        );
    }

    /**
     * @dev Allow fans to boost a creator by spending an ERC-20 `token`.
     * Caller must approve this contract to spend `amount` tokens first.
     * For simplicity, 1 full token (10**decimals) == 10 influence points.
     */
    function boostWithToken(
        address token,
        address creator,
        uint256 amount
    ) external nonReentrant {
        require(
            approvedFanToken != address(0),
            "ReputationManager: no approved fan token"
        );
        require(
            token == approvedFanToken,
            "ReputationManager: token not approved"
        );
        require(amount > 0, "ReputationManager: zero amount");
        SafeERC20.safeTransferFrom(
            IERC20(token),
            msg.sender,
            address(this),
            amount
        );
        // Convert token amount to points using token decimals
        uint8 tokenDecimals = FanToken(token).getTokenDecimal();
        uint256 points = (amount / (10 ** tokenDecimals)) * 10;
        if (points == 0) {
            // if user sent less than 1 token, still credit proportional fractional points (floor to 1)
            points = 1;
        }
        _addScore(creator, points);
        emit Boosted(msg.sender, creator, amount, points);
    }

    /**
     * @dev Owner can withdraw accumulated tokens from this contract.
     */
    function withdrawTokens(
        address token,
        address to,
        uint256 amount
    ) external onlyOwner nonReentrant {
        require(token != address(0), "ReputationManager: zero token");
        SafeERC20.safeTransfer(IERC20(token), to, amount);
        emit TokensWithdrawn(token, to, amount);
    }

    /**
     * @dev Compute tier based on score thresholds.
     * Thresholds:
     * - Bronze: 0 .. 499
     * - Silver: 500 .. 999
     * - Gold: 1000+
     */
    function _computeTier(uint256 score) internal pure returns (Tier) {
        if (score >= 1000) {
            return Tier.Gold;
        } else if (score >= 500) {
            return Tier.Silver;
        } else {
            return Tier.Bronze;
        }
    }

    function tierOf(address creator) external view returns (Tier) {
        return tiers[creator];
    }

    function _tierName(Tier t) internal pure returns (string memory) {
        if (t == Tier.Gold) return "Gold";
        if (t == Tier.Silver) return "Silver";
        return "Bronze";
    }
}
