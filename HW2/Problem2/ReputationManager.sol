// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";
import "./FanToken.sol"; // If you skip bonus token, comment this line + related code

contract ReputationManager is Ownable {
    enum Tier {
        Bronze,
        Silver,
        Gold
    }

    struct CreatorInfo {
        bool registered;
        uint256 score;
        Tier tier;
        uint256 profileTokenId;
    }

    InfluencerNFT public immutable influencerNFT;
    FanToken public fanToken;  // optional
    address public treasury;   // optional destination for FAN tokens

    mapping(address => bool) public isOracle;
    mapping(address => CreatorInfo) public creators;

    uint256 public silverThreshold;
    uint256 public goldThreshold;

    event OracleUpdated(address indexed oracle, bool allowed);
    event TierThresholdsUpdated(uint256 silverThreshold, uint256 goldThreshold);

    event CreatorRegistered(
        address indexed creator,
        uint256 indexed profileTokenId,
        string name,
        string category,
        string metadataURI
    );

    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        Tier newTier
    );

    event FanTokenConfigured(address indexed fanToken, address indexed treasury);
    event InfluenceBoostedWithTokens(
        address indexed creator,
        uint256 tokenAmount,
        uint256 pointsAdded,
        uint256 newScore,
        Tier newTier
    );

    modifier onlyOracleOrOwner() {
        require(msg.sender == owner() || isOracle[msg.sender], "Not oracle or owner");
        _;
    }

    constructor(
        address _influencerNFT,
        uint256 _silverThreshold,
        uint256 _goldThreshold
    )
        Ownable(msg.sender)  // ✅ OZ v5: pass initialOwner
    {
        require(_influencerNFT != address(0), "Zero NFT");
        require(_silverThreshold < _goldThreshold, "Bad thresholds");

        influencerNFT = InfluencerNFT(_influencerNFT);
        silverThreshold = _silverThreshold;
        goldThreshold = _goldThreshold;
    }

    // ---------- Admin / config ----------

    function setOracle(address oracle, bool allowed) external onlyOwner {
        isOracle[oracle] = allowed;
        emit OracleUpdated(oracle, allowed);
    }

    function setThresholds(uint256 _silver, uint256 _gold) external onlyOwner {
        require(_silver < _gold, "Bad thresholds");
        silverThreshold = _silver;
        goldThreshold = _gold;
        emit TierThresholdsUpdated(_silver, _gold);
    }

    // Configure optional FanToken integration
    function setFanToken(address _token, address _treasury) external onlyOwner {
        fanToken = FanToken(_token);
        treasury = _treasury;
        emit FanTokenConfigured(_token, _treasury);
    }

    // ---------- Core logic ----------

    /// @notice Register a creator and mint their profile NFT
    function registerCreator(
        string calldata name,
        string calldata category,
        string calldata metadataURI
    ) external {
        address creator = msg.sender;
        require(!creators[creator].registered, "Already registered");

        uint256 tokenId = influencerNFT.mintProfileNFT(
            creator,
            name,
            category,
            metadataURI
        );

        creators[creator] = CreatorInfo({
            registered: true,
            score: 0,
            tier: Tier.Bronze,
            profileTokenId: tokenId
        });

        emit CreatorRegistered(creator, tokenId, name, category, metadataURI);
        emit InfluenceUpdated(creator, 0, Tier.Bronze);
    }

    /// @notice Update influence score of a creator (e.g., based on likes, donations, etc.)
    function updateScore(address creator, uint256 points)
        external
        onlyOracleOrOwner
    {
        require(creators[creator].registered, "Creator not registered");
        require(points > 0, "No points");

        CreatorInfo storage info = creators[creator];
        info.score += points;

        Tier newTier = _computeTier(info.score);
        info.tier = newTier;

        emit InfluenceUpdated(creator, info.score, newTier);
    }

    /// @notice Optional: boost influence by spending FanTokens
    function boostInfluenceWithTokens(uint256 tokenAmount) external {
        require(address(fanToken) != address(0), "FanToken not set");
        require(creators[msg.sender].registered, "Creator not registered");
        require(tokenAmount > 0, "Amount = 0");
        require(treasury != address(0), "Treasury not set");

        bool ok = fanToken.transferFrom(msg.sender, treasury, tokenAmount);
        require(ok, "Token transfer failed");

        uint256 points = tokenAmount * 10; // 1 FAN = 10 points, adjustable

        CreatorInfo storage info = creators[msg.sender];
        info.score += points;
        Tier newTier = _computeTier(info.score);
        info.tier = newTier;

        emit InfluenceBoostedWithTokens(
            msg.sender,
            tokenAmount,
            points,
            info.score,
            newTier
        );

        emit InfluenceUpdated(msg.sender, info.score, newTier);
    }

    function getCreatorInfo(address creator)
        external
        view
        returns (
            bool registered,
            uint256 score,
            Tier tier,
            uint256 profileTokenId
        )
    {
        CreatorInfo memory info = creators[creator];
        registered = info.registered;
        score = info.score;
        tier = info.tier;
        profileTokenId = info.profileTokenId;
    }

    function _computeTier(uint256 score) internal view returns (Tier) {
        if (score >= goldThreshold) {
            return Tier.Gold;
        } else if (score >= silverThreshold) {
            return Tier.Silver;
        } else {
            return Tier.Bronze;
        }
    }
}