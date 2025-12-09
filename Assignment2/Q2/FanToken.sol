// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

interface IReputationManager {
    function boostFromToken(address creator, uint256 points) external;
}

contract FanToken is ERC20, Ownable(msg.sender) {

    // Address of the ReputationManager contract that will receive boost updates
    IReputationManager public reputationManager;

    // Each token burned gives this many reputation points
    uint256 public constant BOOST_PER_TOKEN = 10;

    // Emitted when the ReputationManager contract is set
    event ReputationManagerSet(address indexed manager);

    // Emitted when a fan burns tokens to boost a creator
    event Boosted(address indexed fan, address indexed creator, uint256 tokenAmount, uint256 points);

    // initialSupply is given in human-readable units and automatically scaled by decimals()
    constructor(uint256 initialSupply)
        ERC20("FanToken", "FAN")         
    {
        uint256 supplyWithDecimals = initialSupply * 10 ** decimals();
        _mint(msg.sender, supplyWithDecimals);
    }

    // Set the ReputationManager contract that will receive boost events
    function setReputationManager(address manager) external onlyOwner {
        require(manager != address(0), "Invalid manager");
        reputationManager = IReputationManager(manager);
        emit ReputationManagerSet(manager);
    }

    // Fan burns FAN tokens to increase a creator's influence score
    function boostInfluencer(address creator, uint256 tokenAmount) external {
        require(creator != address(0), "Invalid creator");
        require(tokenAmount > 0, "Zero amount");
        require(address(reputationManager) != address(0), "Reputation manager not set");

        // Burn the FAN tokens from the caller (fan)
        _burn(msg.sender, tokenAmount);

        // Convert burned tokens into boost points
        uint256 points = tokenAmount * BOOST_PER_TOKEN;

        // Notify the ReputationManager to update the creator's score
        reputationManager.boostFromToken(creator, points);

        emit Boosted(msg.sender, creator, tokenAmount, points);
    }
}
