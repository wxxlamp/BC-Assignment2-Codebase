// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./FanToken.sol";
import "./InfluencerNFT.sol";

// This contract calculates operations related to influence, including social interaction, fan donations, and tokens spent by fans
contract ReputationManager is Ownable {

    // Influence score thresholds for each tier
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;
    uint256 public constant PLATINUM_THRESHOLD = 10000;
    uint256 public constant DIAMOND_THRESHOLD = 50000;

    // Weights for different types of fan interactions
    struct InteractionWeights {
        uint256 like;
        uint256 share;
        uint256 donation;
        uint256 purchase;
        uint256 comment;
        uint256 tokenBoost; // Points per 1e18 FanToken
    }

    InteractionWeights public weights;
    
    // Stores influence scores for each creator
    mapping(address => uint256) public influenceScores;
    
    // Reference to the FanToken and InfluencerNFT contract
    InfluencerNFT public influencerNFT;
    FanToken public fanToken;
    
    // Oracle access control
    mapping(address => bool) public approvedOracles;

    // Events
    event InfluenceUpdated(address creator, uint256 newScore, string tier, uint256 timestamp);
    event InteractionRecorded(address creator, address fan, string interactionType, uint256 points, uint256 timestamp);
    event OracleUpdated(address oracle, bool status, uint256 timestamp);
    event WeightsUpdated(uint256 like, uint256 share, uint256 donation, uint256 purchase, uint256 comment, uint256 tokenBoost, uint256 timestamp);
    event TokenBoostUsed(address creator, address fan, uint256 tokenAmount, uint256 points, uint256 timestamp);
    event InfluencerNFTUpdated(address oldNFT, address newNFT, uint256 timestamp);
    event FanTokenUpdated(address oldToken, address newToken, uint256 timestamp);

    modifier onlyApprovedOracle() {
        require(approvedOracles[msg.sender], "ReputationManager: caller is not an approved oracle");
        _;
    }

    // Constructor initializes contract dependencies and default weights. The deployer is automatically added as an approved oracle.
    constructor() Ownable(msg.sender) {
        weights = InteractionWeights({
            like: 1,
            share: 3,
            donation: 5,
            purchase: 2,
            comment: 2,
            tokenBoost: 10
        });
        
        approvedOracles[msg.sender] = true;
    }

   
    function setInfluencerNFT(address nftAddress) external onlyOwner {
        require(nftAddress != address(0), "ReputationManager: InfluencerNFT address required");
        address oldNFT = address(influencerNFT);
        influencerNFT = InfluencerNFT(nftAddress);
        emit InfluencerNFTUpdated(oldNFT, nftAddress, block.timestamp);
    }

    function setFanToken(address fanTokenAddress) external onlyOwner {
        require(fanTokenAddress != address(0), "ReputationManager: FanToken address required");
        address oldToken = address(fanToken);
        fanToken = FanToken(fanTokenAddress);
        emit FanTokenUpdated(oldToken, fanTokenAddress, block.timestamp);
    }

    // Checks if an address is a registered creator in the InfluencerNFT contract.
    function isCreatorRegistered(address creator) public view returns (bool) {
        return influencerNFT.creators(creator);
    }

    // Allows fans to boost a creator's influence by spending FanTokens.
    function boostWithTokens(address creator, uint256 tokenAmount) external {
        require(isCreatorRegistered(creator), "ReputationManager: creator not registered");
        require(tokenAmount > 0, "ReputationManager: token amount must be positive");
        
        uint256 points = (tokenAmount * weights.tokenBoost) / 1e18;
        require(points > 0, "ReputationManager: insufficient tokens for boost");
        
        // Transfer tokens from fan to THIS CONTRACT
        require(fanToken.transferFrom(msg.sender, address(this), tokenAmount), "ReputationManager: token transfer failed");
        
        // Update influence score and tier
        _increaseScore(creator, points);
        
        emit InteractionRecorded(creator, msg.sender, "token_boost", points, block.timestamp);
        emit TokenBoostUsed(creator, msg.sender, tokenAmount, points, block.timestamp);
    }

    // Calculates the current tier based on influence score.
    function calculateTier(uint256 score) public pure returns (InfluencerNFT.Tier) {
        if (score >= DIAMOND_THRESHOLD) return InfluencerNFT.Tier.Diamond;
        else if (score >= PLATINUM_THRESHOLD) return InfluencerNFT.Tier.Platinum;
        else if (score >= GOLD_THRESHOLD) return InfluencerNFT.Tier.Gold;
        else if (score >= SILVER_THRESHOLD) return InfluencerNFT.Tier.Silver;
        else return InfluencerNFT.Tier.Bronze;
    }

    // Internal function to increase a creator's influence score and update their tier.
    function _increaseScore(address creator, uint256 points) internal {
        uint256 newScore = influenceScores[creator] + points;
        influenceScores[creator] = newScore;
        InfluencerNFT.Tier newTier = calculateTier(newScore);
        influencerNFT.updateCreatorTier(creator, newTier);
        string memory tierName = influencerNFT.getTierName(newTier);
        emit InfluenceUpdated(creator, newScore, tierName, block.timestamp);
    }

    // The influence points are automatically calculated based on the interaction type, using the current weights configuration.
    // @param interactionType The type of interaction as a string. Supported values: "like", "share", "comment", "purchase".
    function updateScore(address creator, string calldata interactionType) external onlyApprovedOracle {
        require(creator != address(0), "ReputationManager: creator cannot be zero address");
        require(isCreatorRegistered(creator), "ReputationManager: creator not registered");

        uint256 points;
        bytes32 hash = keccak256(abi.encodePacked(interactionType));

        if (hash == keccak256(abi.encodePacked("like"))) {
            points = weights.like;
        } else if (hash == keccak256(abi.encodePacked("share"))) {
            points = weights.share;
        } else if (hash == keccak256(abi.encodePacked("comment"))) {
            points = weights.comment;
        } else if (hash == keccak256(abi.encodePacked("purchase"))) {
            points = weights.purchase;
        } else {
            revert("ReputationManager: unsupported interaction type");
        }

        require(points > 0, "ReputationManager: interaction weight must be positive");

        _increaseScore(creator, points);
        emit InteractionRecorded(creator, msg.sender, interactionType, points, block.timestamp);
    }

    // Records a donation interaction. Minimum donation is 0.001 ETH equivalent in value.
    function FanDonation(address creator, uint256 amount) external {
        require(amount > 0, "ReputationManager: donation amount must be positive");
        require(creator != address(0), "ReputationManager: creator cannot be zero address");
        require(isCreatorRegistered(creator), "ReputationManager: creator not registered");
        uint256 points;
        if (amount >= 0.001 ether) {
            points = (amount * weights.donation) / (0.001 ether);
        } else {
            points = 0;
        }
        
        require(points > 0, "ReputationManager: donation amount too small");
        _increaseScore(creator, points);
        emit InteractionRecorded(creator, msg.sender, "donation", points, block.timestamp);
    }


    // Adds a new oracle address that can record interactions.
    function addOracle(address newOracle) external onlyOwner {
        require(newOracle != address(0), "ReputationManager: newOracle cannot be zero address");
        require(!approvedOracles[newOracle], "ReputationManager: Oracle already existed");
        approvedOracles[newOracle] = true;
        emit OracleUpdated(newOracle, true, block.timestamp);
    }

    // Removes oracle.
    function removeOracle(address oracleToRemove) external onlyOwner {
        approvedOracles[oracleToRemove] = false;
        emit OracleUpdated(oracleToRemove, false, block.timestamp);
    }

    // Returns the current influence score and tier name for a creator.
    function getInfluenceInfo(address creator) external view returns (uint256 score, string memory tier) {
        require(creator != address(0), "ReputationManager: creator cannot be zero address");
        require(isCreatorRegistered(creator), "ReputationManager: creator not registered");
        score = influenceScores[creator];
        InfluencerNFT.Tier tierEnum = calculateTier(score);
        tier = influencerNFT.getTierName(tierEnum);
    }

    // Allows the owner to update interaction weights (e.g., adjust scoring policy).
    function updateWeights(
        uint256 like,
        uint256 share,
        uint256 donation,
        uint256 purchase,
        uint256 comment,
        uint256 tokenBoost
    ) external onlyOwner {
        weights = InteractionWeights({
            like: like,
            share: share,
            donation: donation,
            purchase: purchase,
            comment: comment,
            tokenBoost: tokenBoost
        });
        emit WeightsUpdated(like, share, donation, purchase, comment, tokenBoost, block.timestamp);
    }
}