// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./InfluencerNFT.sol";
import "./FanToken.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.0/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {

    InfluencerNFT public nftContract;
    FanToken public fanToken;
    
    uint256 public likeWeight = 1;
    uint256 public shareWeight = 3;
    uint256 public saleWeight = 5;

    event MetricsApplied(address indexed creator, uint256 likes, uint256 shares, uint256 sales, uint256 points);
    event FanBoostApplied(address indexed fan, address indexed creator, uint256 fanTokens, uint256 points);

    constructor() Ownable() {
        fanToken = new FanToken();
        // We do NOT deploy NFT here. We wait for setNFTContract.
    }

    // --- MANUAL LINKING FUNCTION ---
    function setNFTContract(address _nftAddress) external onlyOwner {
        require(_nftAddress != address(0), "Invalid address");
        nftContract = InfluencerNFT(_nftAddress);
    }

    function setWeights(uint256 _likeW, uint256 _shareW, uint256 _saleW) external onlyOwner {
        likeWeight = _likeW;
        shareWeight = _shareW;
        saleWeight = _saleW;
    }

    function updateFromMetrics(address creator, uint256 likes, uint256 shares, uint256 sales) external onlyOwner {
        require(address(nftContract) != address(0), "NFT Contract not set");
        require(creator != address(0), "Invalid creator");

        uint256 points = (likes * likeWeight) + (shares * shareWeight) + (sales * saleWeight);
        require(points > 0, "No points to apply");

        nftContract.updateInfluenceScore(creator, points);
        emit MetricsApplied(creator, likes, shares, sales, points);
    }

    function boostWithFanToken(address creator, uint256 amount) external {
        require(address(nftContract) != address(0), "NFT Contract not set");
        require(creator != address(0), "Invalid creator");
        require(amount > 0, "Amount > 0");

        bool success = fanToken.transferFrom(msg.sender, address(this), amount);
        require(success, "Transfer failed");

        nftContract.updateInfluenceScore(creator, amount);
        emit FanBoostApplied(msg.sender, creator, amount, amount);
    }
}