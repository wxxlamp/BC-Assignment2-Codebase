// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * ReputationManager
 * - Handles influence score updates and tier promotion
 */

import "@openzeppelin/contracts/access/AccessControl.sol";

contract ReputationManager is AccessControl {
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");

    mapping(address => uint256) private _scores; // score record of creator
    mapping(address => bool) private _registered; // register record of creator

    // Tier thresholds upper bounds where Bronze: 0-99, Silver: 100-499, Gold: =>500
    uint256 public bronzeMax = 99;
    uint256 public silverMax = 499;

    event CreatorRegistered(address indexed creator);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierThresholdsUpdated(uint256 bronzeMax, uint256 silverMax);

    // Constructor 
    /// @param admin Authorized admin address when deployed
    constructor(address admin) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(ORACLE_ROLE, admin);
    }

    /// @notice register a creator
    /// @param creator The address of creator to be registered.
    function registerCreator(address creator) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(creator != address(0), "Invalid creator");
        require(!_registered[creator], "Already registered");
        _registered[creator] = true;
        emit CreatorRegistered(creator);
    }

    /// @notice check if the creator is registered or not
    /// @param creator The address of creator to check
    function isRegistered(address creator) external view returns (bool) {
        return _registered[creator];
    }

    /// @notice increases a creator's influence score to simulate verified social interactions
    /// Access restricted to ORACLE_ROLE to ensure only approved system components or oracles can update scores.
    /// @param creator The address of the registered creator whose score is updated
    /// @param points The number of points to add (must be > 0)
    function updateScore(address creator, uint256 points) external onlyRole(ORACLE_ROLE) {
        require(_registered[creator], "Not registered");
        require(points > 0, "Points must be > 0");

        uint256 newScore = _scores[creator] + points;
        _scores[creator] = newScore;

        emit InfluenceUpdated(creator, newScore, _computeTier(newScore));
    }

    /// @notice get a creator's influence score
    /// @param creator The address of the creator
    function getScore(address creator) external view returns (uint256) {
        return _scores[creator];
    }

    /// @notice get a creator's tier
    /// @param creator The address of the creator
    function getTier(address creator) external view returns (string memory) {
        return _computeTier(_scores[creator]);
    }

    /// @notice compute the tier of a creator by the pre-set threshold
    /// @param score The score to compute the corresponding tier
    function _computeTier(uint256 score) internal view returns (string memory) {
        if (score <= bronzeMax) return "Bronze";
        if (score <= silverMax) return "Silver";
        return "Gold";
    }
}