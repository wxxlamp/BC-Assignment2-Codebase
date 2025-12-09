// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title ReputationManager
 * @dev Tracks influence scores for creators and updates their tiers.
 *
 * Matches assignment requirements:
 * - Uses mapping(address => uint) for creator scores.
 * - Provides updateScore(address creator, uint points) restricted to oracles/system.
 * - Emits InfluenceUpdated(address creator, uint newScore, string tier) on score change.
 * - Automatically maps scores to tiers: Bronze -> Silver -> Gold.
 *
 * Optional:
 * - Integrates a simple ERC-20 Fan Token that fans spend to boost influence scores.
 */

import "@openzeppelin/contracts/access/AccessControl.sol";

interface IInfluencerNFT {
    function updateTier(address creator, string calldata newTier) external;
}

interface IFanToken {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract ReputationManager is AccessControl {
    /// @dev Role identifier for oracles / system accounts allowed to update scores.
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");

    /// @dev Mapping from creator address to influence score (required by assignment).
    mapping(address => uint) public creatorScores;

    /// @dev Reference to InfluencerNFT contract to update on-chain tier.
    IInfluencerNFT public influencerNFT;

    /// @dev Optional FanToken used by fans to boost scores.
    IFanToken public fanToken;
    address public fanTokenTreasury;

    /// @dev Thresholds for tier calculation (example values, can be tuned).
    uint public constant SILVER_THRESHOLD = 100;
    uint public constant GOLD_THRESHOLD   = 500;

    /**
     * @dev Event required by the assignment.
     * @param creator  Address of the creator whose score changed.
     * @param newScore New influence score after the update.
     * @param tier     Tier label corresponding to the new score.
     */
    event InfluenceUpdated(address creator, uint newScore, string tier);

    /**
     * @notice Initialize the manager with the InfluencerNFT contract address.
     * @param influencerNFTAddress Address of deployed InfluencerNFT contract.
     */
    constructor(address influencerNFTAddress) {
        require(influencerNFTAddress != address(0), "Invalid NFT address");
        influencerNFT = IInfluencerNFT(influencerNFTAddress);

        // Deployer is admin and initial oracle.
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ORACLE_ROLE, msg.sender);
    }

    /**
     * @notice Set a new InfluencerNFT contract address.
     * @dev Only admin can update this in case of contract upgrade.
     * @param influencerNFTAddress New InfluencerNFT contract address.
     */
    function setInfluencerNFT(address influencerNFTAddress) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(influencerNFTAddress != address(0), "Invalid NFT address");
        influencerNFT = IInfluencerNFT(influencerNFTAddress);
    }

    /**
     * @notice Configure FanToken and treasury address for optional integration.
     * @dev Only admin can call.
     * @param fanTokenAddress Address of the FanToken ERC-20 contract.
     * @param treasury        Address that will receive spent FanTokens.
     */
    function setFanToken(address fanTokenAddress, address treasury)
        external
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        require(fanTokenAddress != address(0), "Invalid FanToken address");
        require(treasury != address(0), "Invalid treasury address");
        fanToken = IFanToken(fanTokenAddress);
        fanTokenTreasury = treasury;
    }

    /**
     * @notice Calculate tier label based on score.
     * @dev Pure function, tier design can be adjusted as needed.
     * @param score Influence score.
     * @return tier Tier label string ("Bronze", "Silver", or "Gold").
     */
    function _computeTier(uint score) internal pure returns (string memory tier) {
        if (score >= GOLD_THRESHOLD) {
            tier = "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            tier = "Silver";
        } else {
            tier = "Bronze";
        }
    }

    /**
     * @notice Internal helper to apply a score increment and update tier.
     * @param creator Creator address.
     * @param points  Number of points to add.
     */
    function _applyScore(address creator, uint points) internal {
        require(creator != address(0), "Invalid creator address");
        require(points > 0, "Points must be greater than zero");

        uint newScore = creatorScores[creator] + points;
        creatorScores[creator] = newScore;

        string memory tier = _computeTier(newScore);

        // Update tier in the NFT contract (on-chain reputation).
        influencerNFT.updateTier(creator, tier);

        // Emit immutable reputation log for analytics/dashboards.
        emit InfluenceUpdated(creator, newScore, tier);
    }

    /**
     * @notice Public helper to read the tier from current score.
     * @param creator Creator address.
     * @return tier Current tier label.
     */
    function getTier(address creator) external view returns (string memory tier) {
        uint score = creatorScores[creator];
        tier = _computeTier(score);
    }

    /**
     * @notice Update the influence score for a creator.
     *
     * @dev This function is required by the assignment with exact signature:
     *      updateScore(address creator, uint points)
     *
     * Requirements:
     * - Only accounts with ORACLE_ROLE can call (system / approved oracles).
     * - Points must be > 0.
     *
     * @param creator Address of the creator whose score will be updated.
     * @param points  Number of points to add to the creator's score.
     */
    function updateScore(address creator, uint points) external onlyRole(ORACLE_ROLE) {
        _applyScore(creator, points);
    }

    /**
     * @notice Optional integration: fans spend FanTokens to boost a creator's influence.
     *
     * Flow:
     * - Fan calls `FanToken.approve(address(this), tokenAmount)`.
     * - Fan calls `boostInfluenceWithToken(creator, tokenAmount)`.
     * - This contract transfers FanTokens from fan to treasury and
     *   increases the creator's score by `tokenAmount` points.
     *
     * @param creator    Creator address to boost.
     * @param tokenAmount Amount of FanTokens to spend.
     */
    function boostInfluenceWithToken(address creator, uint tokenAmount) external {
        require(address(fanToken) != address(0), "FanToken not configured");
        require(fanTokenTreasury != address(0), "Treasury not configured");
        require(tokenAmount > 0, "Token amount must be > 0");

        // Pull FanTokens from the fan into the treasury.
        bool success = fanToken.transferFrom(msg.sender, fanTokenTreasury, tokenAmount);
        require(success, "FanToken transfer failed");

        // Use token amount as points to boost influence.
        _applyScore(creator, tokenAmount);
    }

    /**
     * @notice Grant ORACLE_ROLE to a new oracle / system address.
     * @dev Only admin can manage oracles.
     * @param account Address to be granted ORACLE_ROLE.
     */
    function addOracle(address account) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(account != address(0), "Invalid oracle address");
        _grantRole(ORACLE_ROLE, account);
    }

    /**
     * @notice Revoke ORACLE_ROLE from an address.
     * @dev Only admin can revoke.
     * @param account Address to revoke ORACLE_ROLE from.
     */
    function removeOracle(address account) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _revokeRole(ORACLE_ROLE, account);
    }
}
