// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev ERC-20 based fan token, used to boost creator influence or claim NFT airdrops
 */
contract FanToken is ERC20, Ownable {
    // Changed to immutable: initialized at construction (supports calling decimals())
    uint256 public immutable TOTAL_SUPPLY;

    /**
     * @dev Constructor: Initialize token name, symbol, mint total supply to deployer
     */
    constructor() ERC20("InfluencerFanToken", "IFT") Ownable(msg.sender) {
        // Calculate total supply in constructor (decimals() is initialized at this time)
        TOTAL_SUPPLY = 1_000_000 * 10 ** decimals();
        _mint(msg.sender, TOTAL_SUPPLY);
    }

    /**
     * @dev Fans authorize ReputationManager to spend tokens (used to boost creator scores)
     * @param reputationManager ReputationManager address
     * @param amount Authorized amount
     */
    function approveForBoost(address reputationManager, uint256 amount) external returns (bool) {
        require(reputationManager != address(0), "Invalid ReputationManager address");
        return approve(reputationManager, amount);
    }

    /**
     * @dev Owner can mint additional tokens (optional feature, for airdrops)
     * @param to Recipient address
     * @param amount Mint amount
     */
    function mint(address to, uint256 amount) external onlyOwner {
        require(to != address(0), "Invalid address");
        _mint(to, amount);
    }
}