// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev ERC-20 fan token contract for rewards and interactions
 * @notice Fans can use tokens to boost creator influence or redeem special benefits
 */
contract FanToken is ERC20, Ownable {
    // Reputation manager contract address
    address public reputationManager;
    
    // Token to influence point conversion rate
    uint256 public constant TOKENS_PER_INFLUENCE_POINT = 10;
    
    /**
     * @dev Emitted when tokens are converted to influence
     * @param fan Fan address
     * @param creator Creator address
     * @param tokensSpent Amount of tokens spent
     * @param influencePoints Influence points gained
     */
    event TokensConvertedToInfluence(
        address indexed fan,
        address indexed creator,
        uint256 tokensSpent,
        uint256 influencePoints
    );
    
    /**
     * @dev Constructor
     * @param _reputationManager Reputation manager contract address
     */
    constructor(address _reputationManager) ERC20("FanToken", "FAN") {
        require(_reputationManager != address(0), "FanToken: Invalid reputation manager address");
        reputationManager = _reputationManager;
        
        // Initially mint 1 million tokens to contract deployer
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }
    
    /**
     * @dev Use tokens to boost creator influence
     * @param creator Creator address
     * @param tokenAmount Amount of tokens to spend
     */
    function boostInfluence(address creator, uint256 tokenAmount) external {
        require(creator != address(0), "FanToken: Invalid creator address");
        require(tokenAmount > 0, "FanToken: Token amount must be positive");
        require(balanceOf(msg.sender) >= tokenAmount, "FanToken: Insufficient token balance");
        
        // Calculate influence points that can be gained
        uint256 influencePoints = tokenAmount / TOKENS_PER_INFLUENCE_POINT;
        require(influencePoints > 0, "FanToken: Token amount too small");
        
        // Burn fan's tokens
        _burn(msg.sender, tokenAmount);
        
        // Call reputation manager to increase influence score
        (bool success, ) = reputationManager.call(
            abi.encodeWithSignature("updateScore(address,uint256,string)", creator, influencePoints, "token_boost")
        );
        require(success, "FanToken: Influence update failed");
        
        // Emit conversion event
        emit TokensConvertedToInfluence(msg.sender, creator, tokenAmount, influencePoints);
    }
    
    /**
     * @dev Mint new tokens (can only be called by owner)
     * @param to Recipient address
     * @param amount Amount to mint
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
    
    /**
     * @dev Set reputation manager contract address (can only be called by owner)
     * @param _reputationManager New reputation manager contract address
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        require(_reputationManager != address(0), "FanToken: Invalid address");
        reputationManager = _reputationManager;
    }
}