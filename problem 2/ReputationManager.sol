// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./InfluencerNFT.sol";
import "./FanToken.sol";

contract ReputationManager is Ownable, ReentrancyGuard {
    InfluencerNFT public influencerNFT;
    FanToken public fanToken;

    enum Tier { None, Bronze, Silver, Gold, Platinum, Diamond }

    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;
    uint256 public constant PLATINUM_THRESHOLD = 10000;
    uint256 public constant DIAMOND_THRESHOLD = 50000;
    uint256 public constant TOKEN_BOOST_RATE = 1;
    uint256 public constant MIN_DONATION = 0.001 ether;

    struct ReputationData {
        uint256 influenceScore;
        Tier currentTier;
        uint256 totalLikes;
        uint256 totalShares;
        uint256 totalDonations;
        uint256 totalSales;
        uint256 lastUpdateTime;
    }

    mapping(address => ReputationData) public reputations;
    mapping(address => bool) public authorizedOracles;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierPromoted(address indexed creator, Tier oldTier, Tier newTier, uint256 score);
    event LikeRecorded(address indexed creator, uint256 count);
    event ShareRecorded(address indexed creator, uint256 count);
    event DonationReceived(address indexed creator, address indexed donor, uint256 amount);
    event SaleRecorded(address indexed creator, uint256 amount);
    event InfluenceBoosted(address indexed creator, address indexed booster, uint256 tokenAmount, uint256 pointsAdded);
    event OracleAuthorized(address indexed oracle);
    event OracleRevoked(address indexed oracle);

    modifier onlyOracle() {
        require(authorizedOracles[msg.sender] || msg.sender == owner(), "Not authorized oracle");
        _;
    }

    modifier onlyRegisteredCreator(address creator) {
        require(influencerNFT.isCreator(creator), "Address is not a registered creator");
        _;
    }

    constructor(address _influencerNFT, address _fanToken) Ownable(msg.sender) {
        require(_influencerNFT != address(0), "Invalid NFT address");
        require(_fanToken != address(0), "Invalid token address");
        influencerNFT = InfluencerNFT(_influencerNFT);
        fanToken = FanToken(_fanToken);
    }

    function addOracle(address oracle) external onlyOwner {
        require(oracle != address(0), "Invalid oracle address");
        authorizedOracles[oracle] = true;
        emit OracleAuthorized(oracle);
    }

    function removeOracle(address oracle) external onlyOwner {
        authorizedOracles[oracle] = false;
        emit OracleRevoked(oracle);
    }

    function updateScore(address creator, uint256 points)
        external onlyOracle onlyRegisteredCreator(creator)
    {
        require(points > 0, "Points must be positive");
        _addInfluencePoints(creator, points);
    }

    // 2 points per like
    function recordLikes(address creator, uint256 count)
        external onlyOracle onlyRegisteredCreator(creator)
    {
        require(count > 0, "Count must be positive");
        reputations[creator].totalLikes += count;
        _addInfluencePoints(creator, count * 2);
        emit LikeRecorded(creator, count);
    }

    // 5 points per share
    function recordShares(address creator, uint256 count)
        external onlyOracle onlyRegisteredCreator(creator)
    {
        require(count > 0, "Count must be positive");
        reputations[creator].totalShares += count;
        _addInfluencePoints(creator, count * 5);
        emit ShareRecorded(creator, count);
    }

    // 1 point per 0.01 ETH
    function recordSale(address creator, uint256 amount)
        external onlyOracle onlyRegisteredCreator(creator)
    {
        require(amount > 0, "Amount must be positive");
        reputations[creator].totalSales += amount;
        uint256 points = amount / 0.01 ether;
        if (points > 0) {
            _addInfluencePoints(creator, points);
        }
        emit SaleRecorded(creator, amount);
    }

    // 10 points per 0.01 ETH donated
    function donate(address creator)
        external payable nonReentrant onlyRegisteredCreator(creator)
    {
        require(msg.value >= MIN_DONATION, "Donation too small");

        reputations[creator].totalDonations += msg.value;
        uint256 points = (msg.value * 10) / 0.01 ether;
        _addInfluencePoints(creator, points);

        (bool success, ) = creator.call{value: msg.value}("");
        require(success, "Donation transfer failed");

        emit DonationReceived(creator, msg.sender, msg.value);
    }

    // Burn FAN tokens to boost creator (1 token = 1 point)
    function boostWithTokens(address creator, uint256 tokenAmount)
        external nonReentrant onlyRegisteredCreator(creator)
    {
        require(tokenAmount > 0, "Token amount must be positive");

        fanToken.burnFrom(msg.sender, tokenAmount);
        uint256 pointsToAdd = tokenAmount * TOKEN_BOOST_RATE;
        _addInfluencePoints(creator, pointsToAdd);

        emit InfluenceBoosted(creator, msg.sender, tokenAmount, pointsToAdd);
    }

    function _addInfluencePoints(address creator, uint256 points) internal {
        ReputationData storage rep = reputations[creator];

        uint256 oldScore = rep.influenceScore;
        uint256 newScore = oldScore + points;
        rep.influenceScore = newScore;
        rep.lastUpdateTime = block.timestamp;

        Tier oldTier = rep.currentTier;
        Tier newTier = _calculateTier(newScore);

        if (newTier != oldTier) {
            rep.currentTier = newTier;
            emit TierPromoted(creator, oldTier, newTier, newScore);
        }

        emit InfluenceUpdated(creator, newScore, _tierToString(newTier));
    }

    function _calculateTier(uint256 score) internal pure returns (Tier) {
        if (score >= DIAMOND_THRESHOLD) return Tier.Diamond;
        if (score >= PLATINUM_THRESHOLD) return Tier.Platinum;
        if (score >= GOLD_THRESHOLD) return Tier.Gold;
        if (score >= SILVER_THRESHOLD) return Tier.Silver;
        if (score >= BRONZE_THRESHOLD) return Tier.Bronze;
        return Tier.None;
    }

    function _tierToString(Tier tier) internal pure returns (string memory) {
        if (tier == Tier.Diamond) return "Diamond";
        if (tier == Tier.Platinum) return "Platinum";
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        if (tier == Tier.Bronze) return "Bronze";
        return "None";
    }

    function getReputation(address creator)
        external
        view
        returns (
            uint256 influenceScore,
            string memory tier,
            uint256 totalLikes,
            uint256 totalShares,
            uint256 totalDonations,
            uint256 totalSales
        )
    {
        ReputationData memory rep = reputations[creator];
        return (
            rep.influenceScore,
            _tierToString(rep.currentTier),
            rep.totalLikes,
            rep.totalShares,
            rep.totalDonations,
            rep.totalSales
        );
    }

    function getCreatorTier(address creator) external view returns (Tier) {
        return reputations[creator].currentTier;
    }

    function getInfluenceScore(address creator) external view returns (uint256) {
        return reputations[creator].influenceScore;
    }

    receive() external payable {}
}
