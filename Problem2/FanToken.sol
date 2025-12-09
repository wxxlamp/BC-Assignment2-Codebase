// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";

contract FanToken is ERC20, Ownable {
    InfluencerNFT public influencerNFT;
    ReputationManager public reputationManager;
    
    // Token to influence points conversion rate
    uint256 public constant TOKENS_PER_POINT = 10;
    
    // Airdrop records
    mapping(address => mapping(address => bool)) public airdropClaims;
    
    event TokensSpentForInfluence(
        address indexed fan,
        address indexed creator,
        uint256 tokensSpent,
        uint256 pointsGained
    );
    event AirdropClaimed(
        address indexed fan,
        address indexed creator,
        uint256 tokenId
    );

    constructor(address _influencerNFT, address _reputationManager) 
        ERC20("FanToken", "FAN") 
    {
        influencerNFT = InfluencerNFT(_influencerNFT);
        reputationManager = ReputationManager(_reputationManager);
        
        // Initial mint: 1 million tokens to contract deployer
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }

    // Fans use tokens to boost creator influence
    function boostInfluence(address creator, uint256 tokenAmount) external {
        require(tokenAmount > 0, "Token amount must be positive");
        require(balanceOf(msg.sender) >= tokenAmount, "Insufficient tokens");
        
        // Burn tokens
        _burn(msg.sender, tokenAmount);
        
        // Calculate influence points gained
        uint256 points = tokenAmount / TOKENS_PER_POINT;
        if (points == 0) points = 1;
        
        // Update influence score
        influencerNFT.updateScore(creator, points);
        
        emit TokensSpentForInfluence(msg.sender, creator, tokenAmount, points);
    }

    // Creators airdrop NFTs to fans (fans must hold minimum FanTokens)
    function airdropNFTToFans(
        address[] memory fans,
        uint256 minTokensRequired
    ) external {
        require(influencerNFT.creatorToToken(msg.sender) != 0, "Only creators can airdrop");
        
        for (uint256 i = 0; i < fans.length; i++) {
            address fan = fans[i];
            
            // Check if fan holds enough tokens and hasn't claimed airdrop
            if (balanceOf(fan) >= minTokensRequired && 
                !airdropClaims[fan][msg.sender]) {
                
                airdropClaims[fan][msg.sender] = true;
                emit AirdropClaimed(fan, msg.sender, influencerNFT.creatorToToken(msg.sender));
            }
        }
    }

    // Mint new tokens (owner only)
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}