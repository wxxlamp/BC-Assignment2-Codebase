// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

/// Interface for interacting with ReputationManager
interface IReputationBoost {
    function updateScore(address creator, uint256 points) external;
    function hasRole(bytes32 role, address account) external view returns (bool);
    function ORACLE_ROLE() external view returns (bytes32);
}

contract FanToken is ERC20, AccessControl {
    /// Role identifier for accounts allowed to mint new tokens
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    /// Reference to the ReputationManager contract
    IReputationBoost public reputationManager;

    /// Event emitted when a fan burns tokens to boost a creator
    event BoostedWithFanToken(address indexed fan, address indexed creator, uint256 tokensSpent, uint256 pointsAdded);

    /**
     * Constructor
     * - Grants DEFAULT_ADMIN_ROLE and MINTER_ROLE to deployer.
     */
    constructor(address reputationManager_) ERC20("Fan Token", "FAN") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        reputationManager = IReputationBoost(reputationManager_);
    }

    /**
     * Mint new FanTokens (minter only).
     * - Allows accounts with MINTER_ROLE to create tokens for a recipient.
     */
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        _mint(to, amount);
    }

    /**
     * Burn tokens to boost a creator's influence score.
     * - Fans call this function to spend their tokens.
     * - 1 token burned = 1 point added to creator's score.
     * - Requires this contract to have ORACLE_ROLE in ReputationManager.
     * - Emits BoostedWithFanToken event.
     */
    function boost(address creator, uint256 tokens) external {
        require(tokens > 0, "Zero amount");
        _burn(msg.sender, tokens);

        require(reputationManager.hasRole(reputationManager.ORACLE_ROLE(), address(this)), "Not authorized");
        reputationManager.updateScore(creator, tokens);

        emit BoostedWithFanToken(msg.sender, creator, tokens, tokens);
    }
}
