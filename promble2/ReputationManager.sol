// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.0/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    // 修正：添加Ownable构造函数调用
    constructor() Ownable(msg.sender) {}
    
    // ... 其余代码保持不变 ...
    uint256 public constant BRONZE_THRESHOLD = 100;
    uint256 public constant SILVER_THRESHOLD = 500;
    uint256 public constant GOLD_THRESHOLD = 2000;
    
    struct Creator {
        uint256 score;
        string tier;
        bool registered;
    }
    
    mapping(address => Creator) public creators;
    mapping(address => bool) public approvedOracles;
    
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event OracleApproved(address indexed oracle);
    event OracleRevoked(address indexed oracle);
    
    modifier onlyOracle() {
        require(approvedOracles[msg.sender] || msg.sender == owner(), "Not approved oracle");
        _;
    }
    
    function approveOracle(address oracle) external onlyOwner {
        approvedOracles[oracle] = true;
        emit OracleApproved(oracle);
    }
    
    function revokeOracle(address oracle) external onlyOwner {
        approvedOracles[oracle] = false;
        emit OracleRevoked(oracle);
    }
    
    function registerCreator(address creator) external onlyOracle {
        require(!creators[creator].registered, "Creator already registered");
        
        creators[creator] = Creator({
            score: 0,
            tier: "Bronze",
            registered: true
        });
    }
    
    function updateScore(address creator, uint256 points) external onlyOracle {
        require(creators[creator].registered, "Creator not registered");
        
        creators[creator].score += points;
        _updateTier(creator);
        
        emit InfluenceUpdated(creator, creators[creator].score, creators[creator].tier);
    }
    
    function boostInfluence(address creator, uint256 points) external {
        require(creators[creator].registered, "Creator not registered");
        
        creators[creator].score += points;
        _updateTier(creator);
        
        emit InfluenceUpdated(creator, creators[creator].score, creators[creator].tier);
    }
    
    function _updateTier(address creator) private {
        uint256 score = creators[creator].score;
        
        if (score >= GOLD_THRESHOLD) {
            creators[creator].tier = "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            creators[creator].tier = "Silver";
        } else if (score >= BRONZE_THRESHOLD) {
            creators[creator].tier = "Bronze+";
        } else {
            creators[creator].tier = "Bronze";
        }
    }
    
    function getCreatorInfo(address creator) external view returns (uint256 score, string memory tier) {
        require(creators[creator].registered, "Creator not registered");
        return (creators[creator].score, creators[creator].tier);
    }
}