// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";

/// @title Influencer Reputation Manager
/// @notice Tracks influence scores and tiers (Bronze/Silver/Gold) for creators.
contract ReputationManager is Ownable {
    enum Tier {
        None,
        Bronze,
        Silver,
        Gold
    }

    InfluencerNFT public immutable nft;

    /// @notice Influence score per creator address
    mapping(address => uint256) public scores;

    /// @notice Current tier per creator address
    mapping(address => Tier) public tiers;

    /// @notice Oracle whitelist: only these accounts (or owner) can update scores
    mapping(address => bool) public isOracle;

    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier
    );

    event TierChanged(
        address indexed creator,
        Tier oldTier,
        Tier newTier
    );

    event OracleUpdated(address indexed oracle, bool isAllowed);

    constructor(address nftAddress) Ownable(msg.sender) {
        require(nftAddress != address(0), "Zero NFT address");
        nft = InfluencerNFT(nftAddress);
    }

    modifier onlyOracle() {
        require(
            msg.sender == owner() || isOracle[msg.sender],
            "Not oracle"
        );
        _;
    }

    /// @notice Owner configures oracle accounts (e.g., backend, scoring service)
    function setOracle(address account, bool allowed) external onlyOwner {
        require(account != address(0), "Zero address");
        isOracle[account] = allowed;
        emit OracleUpdated(account, allowed);
    }

    /// @notice Increase influence score for a creator (simulating likes/shares/donations)
    /// @dev Restricted to system/oracles to avoid arbitrary self-boosting.
    function updateScore(address creator, uint256 points) external onlyOracle {
        require(points > 0, "Zero points");
        // Optional: require creator to own a profile NFT
        require(
            nft.creatorTokenId(creator) != 0,
            "Creator has no profile NFT"
        );

        uint256 newScore = scores[creator] + points;
        scores[creator] = newScore;

        Tier oldTier = tiers[creator];
        Tier newTier = _computeTier(newScore);
        if (newTier != oldTier) {
            tiers[creator] = newTier;
            emit TierChanged(creator, oldTier, newTier);
        }

        emit InfluenceUpdated(creator, newScore, _tierToString(newTier));
    }

    // ---------------------------------------------------------
    // Internal tier computation helpers
    // ---------------------------------------------------------

    function _computeTier(uint256 score) internal pure returns (Tier) {
        if (score >= 5000) {
            return Tier.Gold;
        } else if (score >= 1000) {
            return Tier.Silver;
        } else if (score > 0) {
            return Tier.Bronze;
        } else {
            return Tier.None;
        }
    }

    function _tierToString(Tier tier) internal pure returns (string memory) {
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        if (tier == Tier.Bronze) return "Bronze";
        return "None";
    }
}
