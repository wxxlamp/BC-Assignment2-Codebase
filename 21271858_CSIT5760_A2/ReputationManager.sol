// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    struct Creator {
        uint256 score;
        string tier;
        bool initialized;
    }

    mapping(address => Creator) public creators;
    
    // Tier thresholds
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;

    // Events
    event ScoreUpdated(address indexed creator, uint256 oldScore, uint256 newScore);
    event TierChanged(address indexed creator, string oldTier, string newTier);
    event DonationReceived(address indexed creator, address donor, uint256 amount);

    constructor() Ownable(msg.sender) {}

    function initializeCreator(address creator) external {
        require(!creators[creator].initialized, "Creator already initialized");
        
        creators[creator] = Creator({
            score: 0,
            tier: "Bronze",
            initialized: true
        });
    }

    function updateScore(address creator, uint256 points) external onlyOwner {
        require(creators[creator].initialized, "Creator not initialized");
        
        uint256 oldScore = creators[creator].score;
        uint256 newScore = oldScore + points;
        
        creators[creator].score = newScore;
        
        // Check for tier promotion
        string memory oldTier = creators[creator].tier;
        string memory newTier = _calculateTier(newScore);
        
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            creators[creator].tier = newTier;
            emit TierChanged(creator, oldTier, newTier);
        }
        
        emit ScoreUpdated(creator, oldScore, newScore);
    }

    function simulateLike(address creator) external {
        _addPoints(creator, 1);
    }

    function simulateShare(address creator) external {
        _addPoints(creator, 5);
    }

    function simulateDonation(address creator) external payable {
        require(msg.value > 0, "Donation must be greater than 0");
        
        // Each 0.001 ETH = 10 points
        uint256 points = (msg.value * 10) / 0.001 ether;
        _addPoints(creator, points);
        
        emit DonationReceived(creator, msg.sender, msg.value);
        
        // In production, transfer funds to creator
        // payable(creator).transfer(msg.value);
    }

    function getScore(address creator) public view returns (uint256) {
        return creators[creator].score;
    }

    function getTier(address creator) public view returns (string memory) {
        return creators[creator].tier;
    }

    function _addPoints(address creator, uint256 points) private {
        require(creators[creator].initialized, "Creator not initialized");
        
        uint256 oldScore = creators[creator].score;
        uint256 newScore = oldScore + points;
        
        creators[creator].score = newScore;
        
        string memory oldTier = creators[creator].tier;
        string memory newTier = _calculateTier(newScore);
        
        if (keccak256(bytes(oldTier)) != keccak256(bytes(newTier))) {
            creators[creator].tier = newTier;
            emit TierChanged(creator, oldTier, newTier);
        }
        
        emit ScoreUpdated(creator, oldScore, newScore);
    }

    function _calculateTier(uint256 score) private pure returns (string memory) {
        if (score >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            return "Silver";
        } else {
            return "Bronze";
        }
    }
}