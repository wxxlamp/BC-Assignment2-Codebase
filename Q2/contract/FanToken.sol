// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev Simple ERC-20 token used for rewarding/boosting influence.
 */
contract FanToken is ERC20, Ownable {

    uint256 public constant INITIAL_SUPPLY = 1000000 * 10**18; // 1 Million Tokens

    // FIX: Initialize both ERC20 and Ownable base constructors.
    constructor() 
        ERC20("Creator Fan Token", "FAN") 
        Ownable(msg.sender)
    {
        // Mint the initial supply to the contract deployer (Owner)
        _mint(msg.sender, INITIAL_SUPPLY);
    }

    /**
     * @dev Allows the owner to mint new tokens.
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}