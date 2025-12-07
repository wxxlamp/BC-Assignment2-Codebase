// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://raw.githubusercontent.com/OpenZeppelin/openzeppelin-contracts/v4.9.6/contracts/access/Ownable.sol";
import "https://raw.githubusercontent.com/OpenZeppelin/openzeppelin-contracts/v4.9.6/contracts/token/ERC20/IERC20.sol";

/**
 * @title ReputationManager
 * @dev A decentralized reputation system that tracks and updates creator influence scores.
 *      Scores can be increased via authorized oracles (e.g., simulating likes/shares)
 *      or by fans spending FanToken (1 FAN = 1 point).
 *      Tiers (Bronze/Silver/Gold) are automatically assigned based on score thresholds.
 *      All score changes emit verifiable on-chain events for transparency and analytics.
 */
contract ReputationManager is Ownable {
    /// @notice The FanToken ERC-20 contract used for boosting reputation
    IERC20 public fanToken;

    /// @notice Mapping from creator address to their current influence score
    mapping(address => uint256) public scores;

    /// @notice Mapping from address to oracle authorization status
    mapping(address => bool) public authorizedOracles;

    /// @dev Threshold for Silver tier: score >= 1000
    uint256 public constant SILVER_THRESHOLD = 1000;

    /// @dev Threshold for Gold tier: score >= 5000
    uint256 public constant GOLD_THRESHOLD = 5000;

    /**
     * @notice Emitted when a creator's influence score is updated
     * @param creator The Ethereum address of the creator
     * @param newScore The updated influence score
     * @param tier The current reputation tier ("Bronze", "Silver", or "Gold")
     */
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    /**
     * @notice Emitted when an oracle's permission is granted or revoked
     * @param oracle The address being authorized or deauthorized
     * @param allowed True if permission is granted, false if revoked
     */
    event OracleSet(address indexed oracle, bool allowed);

    /**
     * @dev Modifier that restricts function access to the contract owner or authorized oracles
     */
    modifier onlyAuthorized() {
        require(msg.sender == owner() || authorizedOracles[msg.sender], "Not authorized");
        _;
    }

    /**
     * @dev Initializes the contract with the FanToken address
     * @param _fanToken Address of the FanToken ERC-20 contract
     */
    constructor(address _fanToken) {
        fanToken = IERC20(_fanToken);
    }

    /**
     * @notice Grants or revokes oracle permission to update scores (owner-only)
     * @param oracle The address to set permission for
     * @param allowed True to authorize, false to revoke
     */
    function setOracle(address oracle, bool allowed) external onlyOwner {
        authorizedOracles[oracle] = allowed;
        emit OracleSet(oracle, allowed);
    }

    /**
     * @notice Increases a creator's influence score (callable by owner or authorized oracles)
     * @param creator The creator's address
     * @param points The number of points to add (must be > 0)
     */
    function updateScore(address creator, uint256 points) external onlyAuthorized {
        require(creator != address(0), "Invalid creator");
        scores[creator] += points;
        _emitUpdate(creator);
    }

    /**
     * @notice Allows fans to boost a creator's score by spending FanToken
     * @param creator The target creator's address
     * @param tokenAmount Amount of FanToken to spend (in wei)
     * @dev 1 FAN (1e18 wei) = 1 influence point. Tokens are transferred to this contract.
     */
    function boostWithToken(address creator, uint256 tokenAmount) external {
        require(creator != address(0), "Invalid creator");
        require(tokenAmount > 0, "Amount must be > 0");
        fanToken.transferFrom(msg.sender, address(this), tokenAmount);
        scores[creator] += tokenAmount / (10 ** 18);
        _emitUpdate(creator);
    }

    /**
     * @dev Internal helper to emit the InfluenceUpdated event with the correct tier
     * @param creator The creator whose score was updated
     */
    function _emitUpdate(address creator) internal {
        string memory tier = _getTier(scores[creator]);
        emit InfluenceUpdated(creator, scores[creator], tier);
    }

    /**
     * @dev Computes the reputation tier based on the current score
     * @param score The influence score
     * @return The corresponding tier as a string ("Bronze", "Silver", or "Gold")
     */
    function _getTier(uint256 score) internal pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) return "Gold";
        if (score >= SILVER_THRESHOLD) return "Silver";
        return "Bronze";
    }

    /**
     * @notice Returns the current reputation tier of a creator (view function)
     * @param creator The creator's address
     * @return The tier name ("Bronze", "Silver", or "Gold")
     */
    function getTier(address creator) external view returns (string memory) {
        return _getTier(scores[creator]);
    }
}