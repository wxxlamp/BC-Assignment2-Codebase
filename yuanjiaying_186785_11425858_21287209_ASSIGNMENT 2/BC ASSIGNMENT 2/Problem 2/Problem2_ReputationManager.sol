// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    struct CreatorStats {
        uint256 score;
        string tier;
        uint256 lastUpdate;
        uint256 totalBoosts;
    }

    mapping(address => CreatorStats) public creators;
    mapping(address => bool) public authorizedCallers;

    uint256 public constant BRONZE_MIN = 100;
    uint256 public constant SILVER_MIN = 500;
    uint256 public constant GOLD_MIN = 2000;
    uint256 public constant PLATINUM_MIN = 5000;

    event ScoreUpdated(address indexed creator, uint256 newScore, string newTier, string action);
    event TierUpgraded(address indexed creator, string oldTier, string newTier);
    event TokenBoostUsed(address indexed creator, address indexed fan, uint256 points);

    constructor() Ownable(msg.sender) {
        authorizedCallers[msg.sender] = true;
    }

    modifier onlyAuthorized() {
        require(authorizedCallers[msg.sender] || msg.sender == owner(), "Not authorized");
        _;
    }

    function authorizeCaller(address caller, bool status) external onlyOwner {
        authorizedCallers[caller] = status;
    }

    function addPoints(address creator, uint256 points, string calldata action) external onlyAuthorized {
        _addPointsInternal(creator, points, action);
    }

    function addPointsFromToken(address creator, uint256 points, address fan) external {
        require(msg.sender == tx.origin, "Only EOA");

        CreatorStats storage stats = creators[creator];
        string memory oldTier = stats.tier;

        stats.score += points;
        stats.totalBoosts += points;
        stats.lastUpdate = block.timestamp;

        string memory newTier = getTier(stats.score);
        if (!stringsEqual(oldTier, newTier)) {
            stats.tier = newTier;
            emit TierUpgraded(creator, oldTier, newTier);
        }

        emit ScoreUpdated(creator, stats.score, newTier, "token_boost");
        emit TokenBoostUsed(creator, fan, points);
    }

    function batchUpdateScores(
        address[] calldata creatorList,
        uint256[] calldata pointsList,
        string calldata action
    ) external onlyAuthorized {
        require(creatorList.length == pointsList.length, "Length mismatch");

        for(uint i = 0; i < creatorList.length; i++) {
            if (pointsList[i] > 0 && creatorList[i] != address(0)) {
                _addPointsInternal(creatorList[i], pointsList[i], action);
            }
        }
    }

    function _addPointsInternal(address creator, uint256 points, string memory action) internal {
        require(points > 0, "Need points");
        require(creator != address(0), "Bad address");

        CreatorStats storage stats = creators[creator];
        string memory oldTier = stats.tier;

        stats.score += points;
        stats.lastUpdate = block.timestamp;

        string memory newTier = getTier(stats.score);
        if (!stringsEqual(oldTier, newTier)) {
            stats.tier = newTier;
            emit TierUpgraded(creator, oldTier, newTier);
        }

        emit ScoreUpdated(creator, stats.score, newTier, action);
    }

    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= PLATINUM_MIN) return "Platinum";
        if (score >= GOLD_MIN) return "Gold";
        if (score >= SILVER_MIN) return "Silver";
        if (score >= BRONZE_MIN) return "Bronze";
        return "Newcomer";
    }

    function getCreatorStats(address creator) external view returns (CreatorStats memory) {
        return creators[creator];
    }

    function stringsEqual(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(bytes(a)) == keccak256(bytes(b));
    }
}