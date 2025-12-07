// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

/// @title Fan Token
/// @notice Simple ERC20 that fans can spend to boost creators' influence.
contract FanToken is ERC20, Ownable {
    ReputationManager public immutable reputation;

    constructor(address reputationAddress)
        ERC20("Fan Token", "FAN")
        Ownable(msg.sender)
    {
        require(reputationAddress != address(0), "Zero reputation address");
        reputation = ReputationManager(reputationAddress);

        // Initial supply to owner; can be adjusted or minted later.
        _mint(msg.sender, 1_000_000 * 10 ** decimals());
    }

    /// @notice Owner can mint more FAN for campaigns/airdrops
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    /// @notice Fans lock FAN tokens to increase a creator's influence score
    /// @dev In this simple model, FAN are held by this contract (not burned).
    function boostInfluence(address creator, uint256 amount) external {
        require(amount > 0, "Zero amount");

        // Transfer FAN from fan to this contract
        _transfer(msg.sender, address(this), amount);

        // 1 FAN => 10 influence points (you can change the factor)
        uint256 points = (amount / 10 ** decimals()) * 10;
        if (points > 0) {
            reputation.updateScore(creator, points);
        }
    }
}
