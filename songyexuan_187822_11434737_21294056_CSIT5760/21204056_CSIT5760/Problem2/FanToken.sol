// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.3/contracts/token/ERC20/ERC20.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.3/contracts/access/Ownable.sol";

// Interface for ReputationManager
interface ReputationManager {
    function updateScore(address creator, uint256 points) external;
}

/**
 * @title FanToken
 * @dev Fan token contract for enhancing creator engagement
 */
contract FanToken is ERC20, Ownable {
    
    // Reputation manager contract
    ReputationManager public reputationManager;
    
    // Token exchange rate: 1 ETH = 1000 FAN
    uint256 public constant TOKEN_RATE = 1000;
    
    // Token reward events
    event TokensPurchased(address indexed buyer, uint256 ethAmount, uint256 tokenAmount);
    event TokensSpent(address indexed user, address indexed creator, uint256 tokenAmount, uint256 influencePoints);
    
    /**
     * @dev Constructor
     */
    constructor() ERC20("FanToken", "FAN") {
        // Initially mint 1,000,000 tokens to contract deployer
        _mint(msg.sender, 1000000 * 10**decimals());
    }
    
    /**
     * @dev Set reputation manager
     * @param _reputationManager Reputation manager address
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = ReputationManager(_reputationManager);
    }
    
    /**
     * @dev Purchase fan tokens
     */
    function buyTokens() external payable {
        require(msg.value > 0, "Must send ETH to buy tokens");
        
        uint256 tokenAmount = msg.value * TOKEN_RATE;
        _mint(msg.sender, tokenAmount);
        
        emit TokensPurchased(msg.sender, msg.value, tokenAmount);
    }
    
    /**
     * @dev Use tokens to boost creator influence
     * @param creator Creator address
     * @param tokenAmount Token amount
     */
    function boostCreator(address creator, uint256 tokenAmount) external {
        require(tokenAmount > 0, "Token amount must be greater than 0");
        require(balanceOf(msg.sender) >= tokenAmount, "Insufficient token balance");
        
        // Burn tokens
        _burn(msg.sender, tokenAmount);
        
        // Every 10 tokens increase influence by 1 point
        uint256 influencePoints = tokenAmount / 10;
        
        // Call reputation manager to increase influence if set
        if (address(reputationManager) != address(0)) {
            reputationManager.updateScore(creator, influencePoints);
        }
        
        emit TokensSpent(msg.sender, creator, tokenAmount, influencePoints);
    }
    
    /**
     * @dev Airdrop tokens to creator fans (simplified version)
     * @param recipients Recipient addresses array
     * @param amount Amount per address
     */
    function airdropTokens(address[] memory recipients, uint256 amount) external onlyOwner {
        require(amount > 0, "Amount must be greater than 0");
        
        for (uint256 i = 0; i < recipients.length; i++) {
            _mint(recipients[i], amount);
        }
    }
    
    /**
     * @dev Withdraw contract ETH (owner only)
     */
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        payable(owner()).transfer(balance);
    }
}