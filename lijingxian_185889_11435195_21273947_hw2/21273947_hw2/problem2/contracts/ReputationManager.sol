// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";
import "./FanToken.sol";

/**
 * @title ReputationManager
 * @dev Handles influence score updates and tier promotions
 */
contract ReputationManager is Ownable {
    // Influencer NFT contract
    InfluencerNFT public influencerNFT;
    
    // Fan Token contract (optional)
    FanToken public fanToken;
    
    // Score multipliers for different actions
    uint256 public constant LIKE_POINTS = 1;
    uint256 public constant SHARE_POINTS = 5;
    uint256 public constant DONATION_POINTS = 10;
    uint256 public constant PURCHASE_POINTS = 20;
    
    // Oracle addresses
    mapping(address => bool) public authorizedOracles;
    
    // Events
    event InfluenceUpdated(
        address indexed creator,
        uint256 oldScore,
        uint256 newScore,
        string action
    );
    
    event OracleAdded(address indexed oracle);
    event OracleRemoved(address indexed oracle);
    
    modifier onlyOracle() {
        require(authorizedOracles[msg.sender], "Caller is not authorized oracle");
        _;
    }
    
    constructor(address _influencerNFT) Ownable(msg.sender) {
        influencerNFT = InfluencerNFT(_influencerNFT);
    }
    
    /**
     * @dev Set Fan Token contract address
     */
    function setFanToken(address _fanToken) external onlyOwner {
        fanToken = FanToken(_fanToken);
    }
    
    /**
     * @dev Add authorized oracle
     */
    function addOracle(address _oracle) external onlyOwner {
        authorizedOracles[_oracle] = true;
        emit OracleAdded(_oracle);
    }
    
    /**
     * @dev Remove authorized oracle
     */
    function removeOracle(address _oracle) external onlyOwner {
        authorizedOracles[_oracle] = false;
        emit OracleRemoved(_oracle);
    }
    
    /**
     * @dev Update score with specific action
     */
    function updateScoreWithAction(
        address _creator,
        string memory _action
    ) external onlyOracle {
        uint256 points;
        
        if (keccak256(bytes(_action)) == keccak256(bytes("like"))) {
            points = LIKE_POINTS;
        } else if (keccak256(bytes(_action)) == keccak256(bytes("share"))) {
            points = SHARE_POINTS;
        } else if (keccak256(bytes(_action)) == keccak256(bytes("donation"))) {
            points = DONATION_POINTS;
        } else if (keccak256(bytes(_action)) == keccak256(bytes("purchase"))) {
            points = PURCHASE_POINTS;
        } else {
            revert("Invalid action");
        }
        
        _updateInfluenceScore(_creator, points, _action);
    }
    
    /**
     * @dev Boost influence using Fan Tokens
     */
    function boostInfluenceWithTokens(
        address _creator,
        uint256 _tokenAmount
    ) external {
        require(address(fanToken) != address(0), "Fan token not set");
        require(_tokenAmount > 0, "Amount must be positive");
        
        // 1 token (with 18 decimals) = 1 point
        uint256 points = _tokenAmount / (10 ** 18);
        
        require(points > 0, "Token amount too small");
        
        // Transfer tokens from sender to this contract
        fanToken.transferFrom(msg.sender, address(this), _tokenAmount);
        
        _updateInfluenceScore(_creator, points, "token_boost");
    }
    
    /**
     * @dev Update influence score internally
     */
    function _updateInfluenceScore(
        address _creator,
        uint256 _points,
        string memory _action
    ) internal {
        // Get current profile to calculate old score
        InfluencerNFT.CreatorProfile memory profile = influencerNFT.getCreatorProfile(_creator);
        uint256 oldScore = profile.influenceScore;
        uint256 newScore = oldScore + _points;
        
        // Update score in NFT contract
        influencerNFT.updateInfluenceScore(_creator, newScore);
        
        emit InfluenceUpdated(_creator, oldScore, newScore, _action);
    }
    
    /**
     * @dev Get current tier for a creator
     */
    function getCreatorTier(address _creator) external view returns (string memory) {
        InfluencerNFT.CreatorProfile memory profile = influencerNFT.getCreatorProfile(_creator);
        return profile.currentTier;
    }
    
    /**
     * @dev Get current score for a creator
     */
    function getCreatorScore(address _creator) external view returns (uint256) {
        InfluencerNFT.CreatorProfile memory profile = influencerNFT.getCreatorProfile(_creator);
        return profile.influenceScore;
    }
}