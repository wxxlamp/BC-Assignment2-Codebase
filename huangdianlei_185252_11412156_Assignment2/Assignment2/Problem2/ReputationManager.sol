// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";

/// @title Reputation Manager
/// @notice Tracks influence scores and notifies the InfluencerNFT contract
///         whenever scores change. Updates are restricted to the owner
///         or approved oracles, and (optionally) the FanToken contract.
contract ReputationManager is Ownable {
    InfluencerNFT public immutable influencerNFT;

    // On-chain mapping required by spec: address => influence score.
    mapping(address => uint256) public scores;

    // Addresses allowed to call update functions (off-chain oracles, backend).
    mapping(address => bool) public oracles;

    // Optional: FanToken contract that can boost scores.
    address public fanToken;

    event OracleUpdated(address indexed oracle, bool allowed);
    event ScoreIncreased(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore
    );
    event ScoreDecreased(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore
    );

    modifier onlyOracleOrOwner() {
        require(
            msg.sender == owner() || oracles[msg.sender],
            "Not authorized"
        );
        _;
    }

    modifier onlyFanToken() {
        require(msg.sender == fanToken, "Only FanToken");
        _;
    }

    /// @dev Pass msg.sender to Ownable (required in OZ v5).
    constructor(address _influencerNFT) Ownable(msg.sender) {
        require(_influencerNFT != address(0), "Zero address");
        influencerNFT = InfluencerNFT(_influencerNFT);
    }

    /// @notice Set or remove an oracle address.
    function setOracle(address oracle, bool allowed) external onlyOwner {
        oracles[oracle] = allowed;
        emit OracleUpdated(oracle, allowed);
    }

    /// @notice Set the FanToken contract (optional).
    function setFanToken(address _fanToken) external onlyOwner {
        fanToken = _fanToken;
    }

    /// @notice Increase a creator's score by `points`.
    ///         Can only be called by owner or approved oracle.
    function increaseScore(address creator, uint256 points)
        external
        onlyOracleOrOwner
    {
        require(points > 0, "Points must be > 0");
        uint256 oldScore = scores[creator];
        uint256 newScore = oldScore + points;
        _setScore(creator, oldScore, newScore, true);
    }

    /// @notice Decrease a creator's score (e.g., for penalties).
    function decreaseScore(address creator, uint256 points)
        external
        onlyOracleOrOwner
    {
        require(points > 0, "Points must be > 0");
        uint256 oldScore = scores[creator];
        uint256 newScore = points >= oldScore ? 0 : oldScore - points;
        _setScore(creator, oldScore, newScore, false);
    }

    /// @notice Called by FanToken when fans spend tokens to boost influence.
    ///         1 token = 1 influence point (you can change this rule).
    function boostFromToken(address creator, uint256 amount)
        external
        onlyFanToken
    {
        require(amount > 0, "Amount must be > 0");
        uint256 oldScore = scores[creator];
        uint256 newScore = oldScore + amount;
        _setScore(creator, oldScore, newScore, true);
    }

    /// @dev Internal helper to write mapping + notify NFT contract.
    function _setScore(
        address creator,
        uint256 oldScore,
        uint256 newScore,
        bool isIncrease
    ) internal {
        scores[creator] = newScore;

        // Update NFT side (score + tier + event)
        influencerNFT.updateInfluence(creator, newScore);

        if (isIncrease) {
            emit ScoreIncreased(creator, oldScore, newScore);
        } else {
            emit ScoreDecreased(creator, oldScore, newScore);
        }
    }
}
