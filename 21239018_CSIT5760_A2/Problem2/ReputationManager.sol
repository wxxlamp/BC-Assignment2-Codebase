// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

interface IInfluencerNFT {
    function updateTier(uint256 tokenId, string memory newTier) external;
    function creatorToken(address creator) external view returns (uint256);
}

contract ReputationManager is Ownable {
    mapping(address => uint256) public scores;
    mapping(address => string) public tiers;
    mapping(address => bool) public approvedOracles;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    IInfluencerNFT public influencerNFT;

    constructor(address influencerNFTAddress) Ownable(msg.sender) {
        influencerNFT = IInfluencerNFT(influencerNFTAddress);
    }

    modifier onlyOracle() {
        require(approvedOracles[msg.sender], "Caller not authorized oracle");
        _;
    }

    function setOracle(address oracle, bool status) external onlyOwner {
        approvedOracles[oracle] = status;
    }

    function updateScore(address creator, uint256 points) external onlyOracle {
        scores[creator] += points;
        string memory newTier = computeTier(scores[creator]);
        tiers[creator] = newTier;
        emit InfluenceUpdated(creator, scores[creator], newTier);

        // Update tier on InfluencerNFT contract as well
        uint256 tokenId = influencerNFT.creatorToken(creator);
        if (tokenId != 0) {
            influencerNFT.updateTier(tokenId, newTier);
        }
    }

    function computeTier(uint256 score) internal pure returns (string memory) {
        if (score >= 1000) {
            return "Gold";
        } else if (score >= 500) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }
}
