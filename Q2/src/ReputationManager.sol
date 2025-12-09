// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;
    address public systemOracle;

    mapping(address => uint256) public scores;
    mapping(address => string) public currentTier;
    mapping(address => bool) public registered;

    // Tier thresholds
    uint256 public bronzeThreshold = 0;
    uint256 public silverThreshold = 100;
    uint256 public goldThreshold = 500;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    // Pass initialOwner to Ownable!
    constructor(address nftAddr, address _systemOracle, address initialOwner)
        Ownable(initialOwner)
    {
        influencerNFT = InfluencerNFT(nftAddr);
        systemOracle = _systemOracle;
    }

    // Register creator and assign initial bronze tier
    function registerCreator() external {
        require(!registered[msg.sender], "Already registered");
        require(influencerNFT.balanceOf(msg.sender) > 0, "No profile NFT");
        scores[msg.sender] = 0;
        currentTier[msg.sender] = "Bronze";
        registered[msg.sender] = true;
        emit InfluenceUpdated(msg.sender, 0, "Bronze");
    }

    // Update influence score (only callable by System/Oracle)
    function updateScore(address creator, uint256 points) external {
        require(msg.sender == owner() || msg.sender == systemOracle, "Not authorized");
        require(registered[creator], "Creator not registered");
        scores[creator] += points;

        // Check and update tier
        string memory tier;
        if (scores[creator] >= goldThreshold) {
            tier = "Gold";
        } else if (scores[creator] >= silverThreshold) {
            tier = "Silver";
        } else {
            tier = "Bronze";
        }
        // If tier changed, update
        if (
            keccak256(bytes(tier)) != keccak256(bytes(currentTier[creator]))
        ) {
            currentTier[creator] = tier;
        }
        emit InfluenceUpdated(creator, scores[creator], tier);
    }

    // Get creator tier
    function getTier(address creator) external view returns (string memory) {
        return currentTier[creator];
    }
}