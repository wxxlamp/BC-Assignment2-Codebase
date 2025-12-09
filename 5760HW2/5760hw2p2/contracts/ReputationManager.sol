// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title ReputationManager
 * Stores influence scores and computes tiers.
 * updateScore restricted to owner / approved updaters (simulated oracles).
 */
contract ReputationManager is Ownable {
    enum Tier { Bronze, Silver, Gold }

    mapping(address => uint256) public scoreOf;
    mapping(address => bool) public isUpdater;

    uint256 public constant SILVER_THRESHOLD = 100;
    uint256 public constant GOLD_THRESHOLD   = 500;

    IERC20 public fanToken; // optional; can be zero address

    event UpdaterSet(address updater, bool allowed);
    event InfluenceUpdated(address indexed creator, uint256 newScore, Tier tier, string action);

    modifier onlyUpdater() {
        require(msg.sender == owner() || isUpdater[msg.sender], "Not authorized updater");
        _;
    }

    constructor(address fanTokenAddr) Ownable(msg.sender) {
        if (fanTokenAddr != address(0)) {
            fanToken = IERC20(fanTokenAddr);
        }
    }

    function setUpdater(address updater, bool allowed) external onlyOwner {
        require(updater != address(0), "zero address");
        isUpdater[updater] = allowed;
        emit UpdaterSet(updater, allowed);
    }

    function updateScore(address creator, uint256 points, string calldata action) external onlyUpdater {
        require(creator != address(0), "zero creator");
        require(points > 0, "points=0");

        scoreOf[creator] += points;
        Tier t = tierOf(creator);

        emit InfluenceUpdated(creator, scoreOf[creator], t, action);
    }

    function tierOf(address creator) public view returns (Tier) {
        uint256 s = scoreOf[creator];
        if (s >= GOLD_THRESHOLD) return Tier.Gold;
        if (s >= SILVER_THRESHOLD) return Tier.Silver;
        return Tier.Bronze;
    }

    // ----- Optional FanToken boosting -----
    function boostWithFanToken(address creator, uint256 amount) external {
        require(address(fanToken) != address(0), "FanToken disabled");
        require(creator != address(0), "zero creator");
        require(amount > 0, "amount=0");

        // 1 FAN = 1 point
        require(fanToken.transferFrom(msg.sender, address(this), amount), "transferFrom failed");

        scoreOf[creator] += amount;
        Tier t = tierOf(creator);

        emit InfluenceUpdated(creator, scoreOf[creator], t, "FAN_BOOST");
    }
}
