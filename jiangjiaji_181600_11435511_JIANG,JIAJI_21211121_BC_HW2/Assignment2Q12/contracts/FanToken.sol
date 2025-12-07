// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev Simple ERC-20 fan token that fans spend to boost influencer scores
 *      or claim creator NFT airdrops. (+5 bonus points for Assignment 2)
 */
contract FanToken is ERC20, Ownable {
    uint256 public constant INITIAL_SUPPLY = 1000000 * 10**18; // 1 million tokens
    uint256 public constant TOKENS_PER_BOOST = 10 * 10**18; // 10 tokens to boost once

    // Mapping to track authorized spenders (e.g., ReputationManager contract)
    mapping(address => bool) public authorizedSpenders;

    event TokensBurned(address indexed from, uint256 amount, address indexed beneficiary);
    event AuthorizedSpenderAdded(address indexed spender);
    event AuthorizedSpenderRemoved(address indexed spender);

    constructor() ERC20("FanToken", "FAN") {
        _mint(msg.sender, INITIAL_SUPPLY);
    }

    /**
     * @dev Mint new tokens (only owner)
     * @param to Recipient address
     * @param amount Amount to mint
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    /**
     * @dev Add authorized spender (e.g., ReputationManager contract)
     * @param spender Address to authorize
     */
    function addAuthorizedSpender(address spender) external onlyOwner {
        require(spender != address(0), "Invalid spender address");
        authorizedSpenders[spender] = true;
        emit AuthorizedSpenderAdded(spender);
    }

    /**
     * @dev Remove authorized spender
     * @param spender Address to remove
     */
    function removeAuthorizedSpender(address spender) external onlyOwner {
        authorizedSpenders[spender] = false;
        emit AuthorizedSpenderRemoved(spender);
    }

    /**
     * @dev Burn tokens from a fan to boost a creator's influence
     * @param from Fan's address
     * @param amount Amount of tokens to burn
     * @param beneficiary Creator who benefits from the boost
     * @notice Only authorized spenders (ReputationManager) can call this
     */
    function burnForBoost(address from, uint256 amount, address beneficiary) external {
        require(authorizedSpenders[msg.sender], "Not authorized spender");
        require(amount >= TOKENS_PER_BOOST, "Insufficient tokens for boost");
        
        _burn(from, amount);
        emit TokensBurned(from, amount, beneficiary);
    }

    /**
     * @dev Standard burn function for users
     * @param amount Amount to burn
     */
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
}
