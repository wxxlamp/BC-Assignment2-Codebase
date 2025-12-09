// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./InfluencerNFT.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;
    IERC20 public fanToken;

    uint256 public constant POINTS_PER_TOKEN = 1; // 1 Token = 1 Point

    event ScoreBoosted(address indexed fan, address indexed creator, uint256 amount, uint256 pointsAdded);

    constructor(address _influencerNFT, address _fanToken) Ownable(msg.sender) {
        influencerNFT = InfluencerNFT(_influencerNFT);
        fanToken = IERC20(_fanToken);
    }

    // Restricted function to update score (e.g. from off-chain oracle for social interactions)
    function updateScore(address creator, uint256 points) external onlyOwner {
        influencerNFT.updateScore(creator, points);
    }

    // Allow fans to spend tokens to boost a creator's score
    function boostWithTokens(address creator, uint256 amount) external {
        require(amount > 0, "Amount must be greater than 0");
        
        // Transfer tokens from user to this contract (or burn them, or to treasury)
        // Here we transfer to the contract owner (treasury) for simplicity
        require(fanToken.transferFrom(msg.sender, owner(), amount), "Token transfer failed");

        uint256 points = amount * POINTS_PER_TOKEN;
        influencerNFT.updateScore(creator, points);

        emit ScoreBoosted(msg.sender, creator, amount, points);
    }
}
