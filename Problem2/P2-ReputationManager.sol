// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


import "@openzeppelin/contracts/access/AccessControl.sol";

contract ReputationManager is AccessControl {
    /// Role identifier for accounts allowed to update scores
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");

    /// Mapping from creator address to influence score
    mapping(address => uint256) private _scores;
    /// Mapping from creator address to last recorded tier
    mapping(address => string) private _lastTier;

    /// Thresholds for tier calculation (Bronze is default)
    uint256 public silverThreshold;
    uint256 public goldThreshold;

    /// Events emitted on score updates and tier changes
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierChanged(address indexed creator, string oldTier, string newTier);

    /**
     * Constructor
     * - Initializes thresholds with ascending order check.
     * - Grants DEFAULT_ADMIN_ROLE and ORACLE_ROLE to deployer.
     */
    constructor(uint256 silver_, uint256 gold_) {
        require(silver_ > 0, "Silver threshold must be > 0");
        require(silver_ <= gold_, "Invalid thresholds");
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ORACLE_ROLE, msg.sender);
        silverThreshold = silver_;
        goldThreshold = gold_;
    }

    /**
     * Update tier thresholds (admin only).
     * - Requires thresholds to be in ascending order.
     */
    function setThresholds(uint256 silver_, uint256 gold_) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(silver_ > 0, "Silver threshold must be > 0");
        require(silver_ <= gold_, "Invalid thresholds");
        silverThreshold = silver_;
        goldThreshold = gold_;
    }

    /// Return the current score of a creator
    function scoreOf(address creator) external view returns (uint256) {
        return _scores[creator];
    }

    /// Compute the current tier of a creator based on thresholds
    function tierOf(address creator) public view returns (string memory) {
        uint256 s = _scores[creator];
        if (s >= goldThreshold) return "Gold";
        if (s >= silverThreshold) return "Silver";
        return "Bronze"; // Bronze is default if score < silverThreshold
    }

    /**
     * Update the score of a creator (oracle only).
     * - Points must be positive.
     * - Emits InfluenceUpdated on every call.
     * - Emits TierChanged if the creator crosses into a new tier.
     */
    function updateScore(address creator, uint256 points) external onlyRole(ORACLE_ROLE) {
        require(points > 0, "No-op");
        uint256 newScore = _scores[creator] + points;
        _scores[creator] = newScore;

        string memory oldTier = _lastTier[creator];
        string memory newTier = tierOf(creator);

        emit InfluenceUpdated(creator, newScore, newTier);

        if (bytes(oldTier).length == 0 || keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            emit TierChanged(creator, oldTier, newTier);
            _lastTier[creator] = newTier;
        }
    }
}
