// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

/// @title FanToken
/// @notice Simple ERC-20 token that fans can spend to boost creators'
///         influence scores via the ReputationManager.
contract FanToken is ERC20, Ownable {
    ReputationManager public reputationManager;

    /// @dev Pass msg.sender to Ownable (required in OZ v5).
    constructor(uint256 initialSupply)
        ERC20("FanToken", "FAN")
        Ownable(msg.sender)
    {
        // Mint initial supply to deployer (e.g., platform treasury)
        _mint(msg.sender, initialSupply);
    }

    /// @notice Link the ReputationManager contract.
    function setReputationManager(address _manager) external onlyOwner {
        require(_manager != address(0), "Manager zero address");
        reputationManager = ReputationManager(_manager);
    }

    /// @notice Fans call this to boost a creator.
    /// @dev Transfers tokens from fan to this contract and tells
    ///      ReputationManager to add the same amount as score.
    function boostInfluence(address creator, uint256 amount) external {
        require(address(reputationManager) != address(0), "Manager not set");
        require(amount > 0, "Amount must be > 0");

        // Move FAN from fan -> this contract
        _transfer(msg.sender, address(this), amount);

        // Add same amount as influence score
        reputationManager.boostFromToken(creator, amount);
    }
}
