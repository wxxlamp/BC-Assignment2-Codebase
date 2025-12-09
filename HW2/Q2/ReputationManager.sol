// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract ReputationManager is AccessControl, ReentrancyGuard {
    
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    
    enum Tier {
        Bronze,
        Silver,
        Gold,
        Platinum,
        Diamond
    }
    
    enum ActionType {
        Like,
        Share,
        Comment,
        Donation,
        TokenBoost,
        Achievement,
        Collaboration
    }
    
    struct CreatorReputation {
        uint256 totalScore;
        uint256 lifetimeEarnings;
        uint256 lastUpdateBlock;
        uint256 actionCount;
        Tier currentTier;
        bool isRegistered;
    }
    
    struct ActionRecord {
        address creator;
        ActionType actionType;
        uint256 points;
        uint256 timestamp;
        address initiator;
    }
    
    mapping(address => CreatorReputation) public creatorReputations;
    mapping(address => ActionRecord[]) private _actionHistory;
    
    uint256 public constant MAX_HISTORY_LENGTH = 100;
    address public fanToken;
    address public influencerNFT;
    
    uint256 public constant SILVER_THRESHOLD = 1_000;
    uint256 public constant GOLD_THRESHOLD = 5_000;
    uint256 public constant PLATINUM_THRESHOLD = 10_000;
    uint256 public constant DIAMOND_THRESHOLD = 25_000;
    
    mapping(ActionType => uint256) public actionPoints;
    uint256 public minDonationAmount;
    
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier,
        ActionType actionType,
        address indexed initiator
    );
    
    event TierPromotion(
        address indexed creator,
        Tier oldTier,
        Tier newTier,
        uint256 scoreAtPromotion
    );
    
    event DonationReceived(
        address indexed creator,
        address indexed donor,
        uint256 amount,
        uint256 pointsAwarded
    );
    
    event CreatorRegistered(address indexed creator, uint256 timestamp);
    event ActionPointsUpdated(ActionType actionType, uint256 oldPoints, uint256 newPoints);
    
    error CreatorNotRegistered();
    error CreatorAlreadyRegistered();
    error InvalidAddress();
    error InvalidPoints();
    error InsufficientDonation();
    error OnlyInfluencerNFT();
    error Unauthorized();
    
    constructor(address admin) {
        if (admin == address(0)) revert InvalidAddress();
        
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(ADMIN_ROLE, admin);
        _grantRole(ORACLE_ROLE, admin);
        
        actionPoints[ActionType.Like] = 1;
        actionPoints[ActionType.Share] = 3;
        actionPoints[ActionType.Comment] = 2;
        actionPoints[ActionType.Donation] = 10;
        actionPoints[ActionType.TokenBoost] = 1;
        actionPoints[ActionType.Achievement] = 50;
        actionPoints[ActionType.Collaboration] = 25;
        
        minDonationAmount = 0.001 ether;
    }
    
    function setFanToken(address _fanToken) external onlyRole(ADMIN_ROLE) {
        if (_fanToken == address(0)) revert InvalidAddress();
        fanToken = _fanToken;
    }
    
    function setInfluencerNFT(address _influencerNFT) external onlyRole(ADMIN_ROLE) {
        if (_influencerNFT == address(0)) revert InvalidAddress();
        influencerNFT = _influencerNFT;
    }
    
    function registerCreator(address creator) external {
        if (msg.sender != influencerNFT) revert OnlyInfluencerNFT();
        if (creator == address(0)) revert InvalidAddress();
        if (creatorReputations[creator].isRegistered) revert CreatorAlreadyRegistered();
        
        creatorReputations[creator] = CreatorReputation({
            totalScore: 0,
            lifetimeEarnings: 0,
            lastUpdateBlock: block.number,
            actionCount: 0,
            currentTier: Tier.Bronze,
            isRegistered: true
        });
        
        emit CreatorRegistered(creator, block.timestamp);
    }
    
    function updateScore(
        address creator,
        uint256 points,
        ActionType actionType
    ) external onlyRole(ORACLE_ROLE) {
        _updateScore(creator, points, actionType, msg.sender);
    }
    
    function batchUpdateScores(
        address[] calldata creators,
        uint256[] calldata points,
        ActionType[] calldata actionTypes
    ) external onlyRole(ORACLE_ROLE) {
        require(
            creators.length == points.length && points.length == actionTypes.length,
            "Array length mismatch"
        );
        
        for (uint256 i = 0; i < creators.length; i++) {
            _updateScore(creators[i], points[i], actionTypes[i], msg.sender);
        }
    }
    
    function donateToCreator(address creator) external payable nonReentrant {
        if (!creatorReputations[creator].isRegistered) revert CreatorNotRegistered();
        if (msg.value < minDonationAmount) revert InsufficientDonation();
        
        uint256 donationUnits = msg.value / minDonationAmount;
        uint256 points = donationUnits * actionPoints[ActionType.Donation];
        
        creatorReputations[creator].lifetimeEarnings += msg.value;
        
        _updateScore(creator, points, ActionType.Donation, msg.sender);
        
        (bool success, ) = payable(creator).call{value: msg.value}("");
        require(success, "ETH transfer failed");
        
        emit DonationReceived(creator, msg.sender, msg.value, points);
    }
    
    function boostWithTokens(address creator, uint256 points) external nonReentrant {
        if (!creatorReputations[creator].isRegistered) revert CreatorNotRegistered();
        if (points == 0) revert InvalidPoints();
        
        IFanToken(fanToken).burnForBoost(msg.sender, creator, points);
        
        _updateScore(creator, points, ActionType.TokenBoost, msg.sender);
    }
    
    function setActionPoints(
        ActionType actionType,
        uint256 newPoints
    ) external onlyRole(ADMIN_ROLE) {
        uint256 oldPoints = actionPoints[actionType];
        actionPoints[actionType] = newPoints;
        
        emit ActionPointsUpdated(actionType, oldPoints, newPoints);
    }
    
    function setMinDonationAmount(uint256 _minAmount) external onlyRole(ADMIN_ROLE) {
        minDonationAmount = _minAmount;
    }
    
    function getCreatorTier(address creator) external view returns (Tier) {
        return creatorReputations[creator].currentTier;
    }
    
    function getCreatorTierString(address creator) external view returns (string memory tierName) {
        return _tierToString(creatorReputations[creator].currentTier);
    }
    
    function getCreatorReputation(
        address creator
    ) external view returns (CreatorReputation memory reputation) {
        return creatorReputations[creator];
    }
    
    function getActionHistory(
        address creator
    ) external view returns (ActionRecord[] memory history) {
        return _actionHistory[creator];
    }
    
    function pointsToNextTier(address creator) external view returns (uint256 pointsNeeded) {
        CreatorReputation memory rep = creatorReputations[creator];
        
        if (rep.currentTier == Tier.Diamond) return 0;
        
        uint256 nextThreshold;
        if (rep.currentTier == Tier.Bronze) nextThreshold = SILVER_THRESHOLD;
        else if (rep.currentTier == Tier.Silver) nextThreshold = GOLD_THRESHOLD;
        else if (rep.currentTier == Tier.Gold) nextThreshold = PLATINUM_THRESHOLD;
        else nextThreshold = DIAMOND_THRESHOLD;
        
        return nextThreshold - rep.totalScore;
    }
    
    function isCreatorRegistered(address creator) external view returns (bool) {
        return creatorReputations[creator].isRegistered;
    }
    
    function _updateScore(
        address creator,
        uint256 points,
        ActionType actionType,
        address initiator
    ) internal {
        if (!creatorReputations[creator].isRegistered) revert CreatorNotRegistered();
        if (points == 0) revert InvalidPoints();
        
        CreatorReputation storage rep = creatorReputations[creator];
        Tier oldTier = rep.currentTier;
        
        rep.totalScore += points;
        rep.lastUpdateBlock = block.number;
        rep.actionCount += 1;
        
        Tier newTier = _calculateTier(rep.totalScore);
        rep.currentTier = newTier;
        
        _recordAction(creator, actionType, points, initiator);
        
        emit InfluenceUpdated(
            creator,
            rep.totalScore,
            _tierToString(newTier),
            actionType,
            initiator
        );
        
        if (newTier != oldTier) {
            emit TierPromotion(creator, oldTier, newTier, rep.totalScore);
        }
    }
    
    function _recordAction(
        address creator,
        ActionType actionType,
        uint256 points,
        address initiator
    ) internal {
        ActionRecord memory record = ActionRecord({
            creator: creator,
            actionType: actionType,
            points: points,
            timestamp: block.timestamp,
            initiator: initiator
        });
        
        if (_actionHistory[creator].length >= MAX_HISTORY_LENGTH) {
            for (uint256 i = 0; i < _actionHistory[creator].length - 1; i++) {
                _actionHistory[creator][i] = _actionHistory[creator][i + 1];
            }
            _actionHistory[creator].pop();
        }
        
        _actionHistory[creator].push(record);
    }
    
    function _calculateTier(uint256 score) internal pure returns (Tier) {
        if (score >= DIAMOND_THRESHOLD) return Tier.Diamond;
        if (score >= PLATINUM_THRESHOLD) return Tier.Platinum;
        if (score >= GOLD_THRESHOLD) return Tier.Gold;
        if (score >= SILVER_THRESHOLD) return Tier.Silver;
        return Tier.Bronze;
    }
    
    function _tierToString(Tier tier) internal pure returns (string memory) {
        if (tier == Tier.Diamond) return "Diamond";
        if (tier == Tier.Platinum) return "Platinum";
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        return "Bronze";
    }
}

interface IFanToken {
    function burnForBoost(address fan, address creator, uint256 points) external returns (uint256);
}
