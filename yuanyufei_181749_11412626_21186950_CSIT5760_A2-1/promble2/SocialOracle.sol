// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// 简化接口定义 - 不使用Ownable
interface IReputationManager {
    function updateScore(address creator, uint256 points) external;
    function isCreatorRegistered(address creator) external view returns (bool);
}

contract SocialOracle {
    address public reputationManager;
    address public owner; // 手动实现owner管理
    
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
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
    
    constructor(address _reputationManager) {
        reputationManager = _reputationManager;
        owner = msg.sender; // 设置部署者为owner
    }
    
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
    }
    
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "New owner cannot be zero address");
        owner = newOwner;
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