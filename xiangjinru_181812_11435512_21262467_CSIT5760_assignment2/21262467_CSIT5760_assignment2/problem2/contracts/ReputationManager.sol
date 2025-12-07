// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "./InfluencerNFT.sol"; // Import NFT contract interface


/**
 * @title ReputationManager
 * @dev Manages creator influence scores, tier promotions, supports subsequent association with NFT contracts (solves circular dependency)
 */
contract ReputationManager is Ownable, ReentrancyGuard {
    // State variable: Associated creator NFT contract (set via setter later)
    InfluencerNFT public influencerNFT;
    
    // Creator address → Influence score
    mapping(address => uint256) public creatorScores;
    
    // Authorized oracle address → Permission status
    mapping(address => bool) public approvedOracles;


    // Event: Influence score updated (for off-chain logging/analysis)
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier,
        uint256 timestamp
    );


    // Modifier: Only authorized oracles can call
    modifier onlyOracle() {
        require(approvedOracles[msg.sender], "Not approved oracle");
        _;
    }


    /**
     * @dev Constructor: No need to pass NFT address (solves circular dependency)
     * Automatically sets deployer (MetaMask address) as contract Owner + initial authorized oracle
     */
    constructor() Ownable(msg.sender) {
        approvedOracles[msg.sender] = true;
    }


    /**
     * @dev (New) Set the address of the associated InfluencerNFT contract (only Owner can call)
     * @param _influencerNFT Address of the deployed InfluencerNFT contract
     */
    function setInfluencerNFT(address _influencerNFT) external onlyOwner {
        require(_influencerNFT != address(0), "Invalid InfluencerNFT address");
        influencerNFT = InfluencerNFT(_influencerNFT);
    }


    /**
     * @dev Add authorized oracle (only Owner can call, for verifying social interaction/donation data)
     * @param oracle Oracle address
     */
    function addOracle(address oracle) external onlyOwner {
        require(oracle != address(0), "Invalid oracle address");
        approvedOracles[oracle] = true;
    }


    /**
     * @dev Remove authorized oracle (only Owner can call)
     * @param oracle Authorized oracle address
     */
    function removeOracle(address oracle) external onlyOwner {
        require(approvedOracles[oracle], "Oracle not approved");
        approvedOracles[oracle] = false;
    }


    /**
     * @dev Authorized oracle updates creator score (only registered creators can be updated)
     * @param creator Creator address
     * @param points Additional points (must be positive)
     */
    function updateScore(address creator, uint256 points) external onlyOracle nonReentrant {
        // Security check: Ensure NFT contract is associated
        require(address(influencerNFT) != address(0), "InfluencerNFT not set yet");
        // Check if creator is registered in NFT contract
        require(influencerNFT.isRegistered(creator), "Creator not registered");
        // Ensure positive score increase
        require(points > 0, "Points must be positive");

        // Update score
        uint256 newScore = creatorScores[creator] + points;
        creatorScores[creator] = newScore;

        // Calculate current tier and emit event
        string memory tier = influencerNFT.getTier(newScore);
        emit InfluenceUpdated(creator, newScore, tier, block.timestamp);
    }


    /**
     * @dev Query creator's current tier
     * @param creator Creator address
     * @return Current tier (Bronze/Silver/Gold)
     */
    function getCreatorTier(address creator) external view returns (string memory) {
        // Security check: Ensure NFT contract is associated
        require(address(influencerNFT) != address(0), "InfluencerNFT not set yet");
        // Check if creator is registered
        require(influencerNFT.isRegistered(creator), "Creator not registered");
        
        return influencerNFT.getTier(creatorScores[creator]);
    }
}