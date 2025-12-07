// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public nft;

    constructor(address _nft) Ownable(msg.sender) {
        nft = InfluencerNFT(_nft);
    }

    function updateScore(address creator, uint256 points) external onlyOwner {
        uint256 newScore = nft.influenceScores(creator) + points;
        nft.updateInfluence(creator, newScore);
    }
}
