// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";
import "./InfluencerNFT.sol";


contract FanToken is ERC20, Ownable {
    ReputationManager public reputationManager;
    InfluencerNFT public influencerNFT;
    
    // Token to influence points conversion rate
    uint256 public constant TOKENS_PER_POINT = 10;
    

    event InfluenceBoosted(
        address indexed fan,
        address indexed creator,
        uint256 tokensSpent,
        uint256 pointsAdded
    );
    
    event TokensPurchased(
        address indexed buyer,
        uint256 ethAmount,
        uint256 tokenAmount
    );

   
    constructor(
        address _reputationManager,
        address _influencerNFT,
        address initialOwner
    ) ERC20("FanToken", "FAN") Ownable(initialOwner) {
        reputationManager = ReputationManager(_reputationManager);
        influencerNFT = InfluencerNFT(_influencerNFT);
        
        // Mint initial supply to contract deployer for testing
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }

    // Use tokens to boost creator influence
   
    function boostInfluence(address creator, uint256 tokenAmount) external {
        require(tokenAmount > 0, "Amount must be positive");
        require(creator != msg.sender, "Cannot boost yourself");
        require(influencerNFT.getTokenIdByCreator(creator) > 0, "Creator not registered");
        
        // Calculate influence points to add
        uint256 pointsToAdd = tokenAmount / TOKENS_PER_POINT;
        require(pointsToAdd > 0, "Insufficient tokens for points");
        
        // Check user balance
        require(balanceOf(msg.sender) >= tokenAmount, "Insufficient token balance");
        
        // Transfer tokens from user to contract
        _transfer(msg.sender, address(this), tokenAmount);
        
        // Update creator reputation score
        reputationManager.updateScore(creator, pointsToAdd);
        
        emit InfluenceBoosted(msg.sender, creator, tokenAmount, pointsToAdd);
    }

    // Purchase tokens with ETH 
    function purchaseTokens() external payable {
        require(msg.value > 0, "Must send ETH to purchase tokens");
        
        // Calculate token amount: 1 ETH = 1000 FAN
        uint256 tokenAmount = msg.value * 1000;
        
        // Mint tokens to buyer
        _mint(msg.sender, tokenAmount);
        
        emit TokensPurchased(msg.sender, msg.value, tokenAmount);
    }

    // Withdraw accumulated tokens from contract
    function withdrawTokens() external onlyOwner {
        uint256 balance = balanceOf(address(this));
        require(balance > 0, "No tokens to withdraw");
        _transfer(address(this), owner(), balance);
    }

    // Withdraw ETH from contract (owner only)
    function withdrawETH() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH to withdraw");
        payable(owner()).transfer(balance);
    }

    // Airdrop tokens to users for testing (owner only)
    function airdrop(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    // Calculate influence points for given token amount
    function calculatePointsForTokens(uint256 tokenAmount) external pure returns (uint256) {
        return tokenAmount / TOKENS_PER_POINT;
    }

    // Calculate tokens needed for desired influence points
    function calculateTokensForPoints(uint256 points) external pure returns (uint256) {
        return points * TOKENS_PER_POINT;
    }

}