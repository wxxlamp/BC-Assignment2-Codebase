// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;

    // Mapping of creator scores
    mapping(address => uint256) public influenceScore;

    // Event emitted when score updates
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    constructor(address nftAddress) Ownable(msg.sender) {
    influencerNFT = InfluencerNFT(nftAddress);
}


    // Update influence score, only callable by owner or approved oracle
    function updateScore(address creator, uint256 points) external onlyOwner {
        influenceScore[creator] += points;

        // Update tier based on new score
        string memory newTier = _computeTier(influenceScore[creator]);

        // Update NFT tier
        influencerNFT.updateTier(creator, newTier);

        emit InfluenceUpdated(creator, influenceScore[creator], newTier);
    }

    // Tier computation logic
    function _computeTier(uint256 score) internal pure returns (string memory) {
        if (score >= 1000) {
            return "Gold";
        } else if (score >= 500) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }

    // Get creator tier
    function getTier(address creator) external view returns (string memory) {
        return _computeTier(influenceScore[creator]);
    }
}
