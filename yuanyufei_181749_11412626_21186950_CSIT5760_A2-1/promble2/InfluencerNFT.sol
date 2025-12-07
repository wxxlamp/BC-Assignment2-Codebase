// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.0/contracts/access/Ownable.sol";

// 简化接口定义
interface IReputationManager {
    function updateScore(address creator, uint256 points) external;
    function isCreatorRegistered(address creator) external view returns (bool);
}

contract SocialOracle is Ownable {
    address public reputationManager;
    
    uint256 public constant LIKE_POINTS = 1;
    uint256 public constant SHARE_POINTS = 5;
    uint256 public constant COMMENT_POINTS = 2;
    uint256 public constant FOLLOW_POINTS = 3;
    
    mapping(address => uint256) public likeCount;
    mapping(address => uint256) public shareCount;
    mapping(address => uint256) public commentCount;
    mapping(address => uint256) public followCount;
    mapping(address => uint256) public donationAmount;
    
    event LikeRecorded(address indexed creator, address indexed fan);
    event ShareRecorded(address indexed creator, address indexed fan);
    event CommentRecorded(address indexed creator, address indexed fan);
    event FollowRecorded(address indexed creator, address indexed fan);
    event DonationRecorded(address indexed creator, address indexed donor, uint256 amount, uint256 points);
    
    constructor(address _reputationManager) {
    reputationManager = _reputationManager;
}
    
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
    }
    
    function recordLike(address creator) external {
        require(reputationManager != address(0), "ReputationManager not set");
        require(IReputationManager(reputationManager).isCreatorRegistered(creator), "Creator not registered");
        
        likeCount[creator]++;
        IReputationManager(reputationManager).updateScore(creator, LIKE_POINTS);
        
        emit LikeRecorded(creator, msg.sender);
    }
    
    function recordShare(address creator) external {
        require(reputationManager != address(0), "ReputationManager not set");
        require(IReputationManager(reputationManager).isCreatorRegistered(creator), "Creator not registered");
        
        shareCount[creator]++;
        IReputationManager(reputationManager).updateScore(creator, SHARE_POINTS);
        
        emit ShareRecorded(creator, msg.sender);
    }
    
    function recordComment(address creator) external {
        require(reputationManager != address(0), "ReputationManager not set");
        require(IReputationManager(reputationManager).isCreatorRegistered(creator), "Creator not registered");
        
        commentCount[creator]++;
        IReputationManager(reputationManager).updateScore(creator, COMMENT_POINTS);
        
        emit CommentRecorded(creator, msg.sender);
    }
    
    function recordFollow(address creator) external {
        require(reputationManager != address(0), "ReputationManager not set");
        require(IReputationManager(reputationManager).isCreatorRegistered(creator), "Creator not registered");
        
        followCount[creator]++;
        IReputationManager(reputationManager).updateScore(creator, FOLLOW_POINTS);
        
        emit FollowRecorded(creator, msg.sender);
    }
    
    function recordDonation(address creator, uint256 amount) external {
        require(reputationManager != address(0), "ReputationManager not set");
        require(IReputationManager(reputationManager).isCreatorRegistered(creator), "Creator not registered");
        require(amount > 0, "Donation amount must be positive");
        
        uint256 points = amount / 10**16;
        if (points < 1) points = 1;
        
        donationAmount[creator] += amount;
        IReputationManager(reputationManager).updateScore(creator, points);
        
        emit DonationRecorded(creator, msg.sender, amount, points);
    }
}