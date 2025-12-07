// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ReputationManager
 * @dev Handles business logic for interactions, donations, and score updates.
 */
contract ReputationManager is Ownable {
    InfluencerNFT public nftContract;
    IERC20 public fanToken;

    // Configuration
    uint256 public constant POINTS_PER_TOKEN = 10; 
    address public treasury; // Where tokens go

    constructor(address _nftAddress, address _tokenAddress, address _treasury) Ownable(msg.sender) {
        nftContract = InfluencerNFT(_nftAddress);
        fanToken = IERC20(_tokenAddress);
        treasury = _treasury;
    }

    /**
     * @dev Fans pay tokens to boost a creator's score.
     */
    function boostWithTokens(address _creator, uint256 _tokenAmount) external {
        require(_tokenAmount > 0, "Amount must be > 0");
        
        // Transfer tokens from Fan to Treasury
        bool success = fanToken.transferFrom(msg.sender, treasury, _tokenAmount);
        require(success, "Token transfer failed");

        // Calculate points
        uint256 points = _tokenAmount * POINTS_PER_TOKEN;

        // Update score via NFT contract
        nftContract.updateScore(_creator, points);
    }

    /**
     * @dev Restricted function for Verified Social Interactions (e.g., Oracle backend calls this).
     * Represents likes, shares, etc.
     */
    function reportSocialInteraction(address _creator, uint256 _points) external onlyOwner {
        nftContract.updateScore(_creator, _points);
    }
}