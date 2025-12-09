// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    address public influencerNFTAddress;
    address public fanTokenAddress;

    // Whitelisted addresses that can update scores (oracles, admin)
    mapping(address => bool) public scoreUpdaters;

    event ScoreUpdated(address indexed creator, uint256 pointsAdded);
    event OracleWhitelisted(address indexed oracle, bool isWhitelisted);

    constructor(address _influencerNFTAddress) Ownable(msg.sender) {
        influencerNFTAddress = _influencerNFTAddress;
    }

    function setFanToken(address _fanTokenAddress) external onlyOwner {
        fanTokenAddress = _fanTokenAddress;
    }

    function whitelistOracle(address oracle, bool status) external onlyOwner {
        scoreUpdaters[oracle] = status;
        emit OracleWhitelisted(oracle, status);
    }

    function updateCreatorScore(
        address creator,
        uint256 tokenId,
        uint256 points
    ) external {
        require(scoreUpdaters[msg.sender], "Not whitelisted");
        require(points > 0, "Points must be positive");

        // In a real implementation, you would interact with the InfluencerNFT contract here
        emit ScoreUpdated(creator, points);
    }

    // Simulate social interactions that increase score
    function simulateLike(uint256 tokenId) external {
        _updateInfluencerNFT(tokenId, 1);
    }

    function simulateShare(uint256 tokenId) external {
        _updateInfluencerNFT(tokenId, 5);
    }

    function simulateDonation(uint256 tokenId, uint256 amount) external {
        _updateInfluencerNFT(tokenId, amount / 10); // 10% of donation value as points
    }

    function _updateInfluencerNFT(uint256 tokenId, uint256 points) internal {
        // In a real implementation, this would call InfluencerNFT.updateScore
    }
}