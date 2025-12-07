// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;

    // Interaction types and corresponding scores
    mapping(string => uint256) public interactionScores;
    
    // Event: Interaction recorded
    event InteractionRecorded(
        address indexed creator,
        string interactionType,
        uint256 points,
        uint256 timestamp
    );

    constructor(address _influencerNFT) {
        influencerNFT = InfluencerNFT(_influencerNFT);
        
        // Initialize interaction scores
        interactionScores["like"] = 1;
        interactionScores["share"] = 3;
        interactionScores["donation"] = 5;
        interactionScores["purchase"] = 10;
    }

    // Record social interaction
    function recordInteraction(address creator, string memory interactionType) external onlyOwner {
        uint256 points = interactionScores[interactionType];
        require(points > 0, "Invalid interaction type");
        
        influencerNFT.updateScore(creator, points);
        
        emit InteractionRecorded(creator, interactionType, points, block.timestamp);
    }

    // Record donation (custom points based on amount)
    function recordDonation(address creator, uint256 amount) external onlyOwner {
        // 0.01 ETH = 1 point (adjustable as needed)
        uint256 points = amount / 0.01 ether;
        if (points == 0) points = 1; // Minimum 1 point
        
        influencerNFT.updateScore(creator, points);
        
        emit InteractionRecorded(creator, "donation", points, block.timestamp);
    }

    // Set interaction score
    function setInteractionScore(string memory interactionType, uint256 points) external onlyOwner {
        interactionScores[interactionType] = points;
    }
}