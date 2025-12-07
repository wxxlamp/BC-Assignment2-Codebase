// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";

/**
 * @title FanToken
 * @dev ERC-20 token that fans can use to boost creator influence or claim NFT airdrops
 * @notice Implements a reward system for platform engagement
 */
contract FanToken is ERC20, Ownable {
    // Reference to InfluencerNFT contract
    InfluencerNFT public influencerNFT;
    
    // Token economics
    uint256 public constant INITIAL_SUPPLY = 1_000_000 * 10**18; // 1 million tokens
    uint256 public constant BOOST_COST = 100 * 10**18; // 100 tokens per boost
    uint256 public constant BOOST_POINTS = 50; // 50 influence points per boost
    
    // Airdrop settings
    uint256 public constant AIRDROP_AMOUNT = 1000 * 10**18; // 1000 tokens
    mapping(address => bool) public hasClaimedAirdrop;
    
    // Boost tracking
    mapping(address => mapping(address => uint256)) public fanBoosts; // fan => creator => boost count
    mapping(address => uint256) public totalBoostsReceived; // creator => total boosts
    
    // Events
    event TokensEarned(
        address indexed user,
        uint256 amount,
        string reason,
        uint256 timestamp
    );
    
    event InfluenceBoosted(
        address indexed fan,
        address indexed creator,
        uint256 tokensBurned,
        uint256 pointsAwarded,
        uint256 timestamp
    );
    
    event AirdropClaimed(
        address indexed creator,
        uint256 amount,
        uint256 timestamp
    );
    
    /**
     * @dev Constructor mints initial supply and sets NFT contract
     * @param _influencerNFT Address of the InfluencerNFT contract
     */
    constructor(address _influencerNFT) ERC20("FanToken", "FAN") Ownable(msg.sender) {
        require(_influencerNFT != address(0), "Invalid NFT contract address");
        influencerNFT = InfluencerNFT(_influencerNFT);
        
        // Mint initial supply to contract owner
        _mint(msg.sender, INITIAL_SUPPLY);
    }
    
    /**
     * @dev Boost a creator's influence by spending tokens
     * @param creator Address of the creator to boost
     */
    function boostInfluence(address creator) external {
        require(influencerNFT.isCreator(creator), "Creator not registered");
        require(balanceOf(msg.sender) >= BOOST_COST, "Insufficient token balance");
        require(msg.sender != creator, "Cannot boost yourself");
        
        // Burn tokens from fan
        _burn(msg.sender, BOOST_COST);
        
        // Update influence score
        influencerNFT.updateInfluence(creator, BOOST_POINTS);
        
        // Track boost
        fanBoosts[msg.sender][creator]++;
        totalBoostsReceived[creator]++;
        
        emit InfluenceBoosted(
            msg.sender,
            creator,
            BOOST_COST,
            BOOST_POINTS,
            block.timestamp
        );
    }
    
    /**
     * @dev Claim airdrop for registered creators (one-time)
     */
    function claimCreatorAirdrop() external {
        require(influencerNFT.isCreator(msg.sender), "Not a registered creator");
        require(!hasClaimedAirdrop[msg.sender], "Airdrop already claimed");
        
        hasClaimedAirdrop[msg.sender] = true;
        
        // Mint tokens to creator
        _mint(msg.sender, AIRDROP_AMOUNT);
        
        emit AirdropClaimed(msg.sender, AIRDROP_AMOUNT, block.timestamp);
    }
    
    /**
     * @dev Reward tokens to users for platform engagement (owner only)
     * @param user Address to reward
     * @param amount Amount of tokens to mint
     * @param reason Reason for the reward
     */
    function rewardTokens(
        address user,
        uint256 amount,
        string memory reason
    ) external onlyOwner {
        require(user != address(0), "Invalid user address");
        require(amount > 0, "Amount must be greater than zero");
        
        _mint(user, amount);
        
        emit TokensEarned(user, amount, reason, block.timestamp);
    }
    
    /**
     * @dev Batch reward tokens to multiple users
     * @param users Array of user addresses
     * @param amounts Array of token amounts
     * @param reason Reason for the rewards
     */
    function batchRewardTokens(
        address[] calldata users,
        uint256[] calldata amounts,
        string memory reason
    ) external onlyOwner {
        require(users.length == amounts.length, "Array length mismatch");
        require(users.length > 0, "Empty arrays");
        
        for (uint256 i = 0; i < users.length; i++) {
            if (users[i] != address(0) && amounts[i] > 0) {
                _mint(users[i], amounts[i]);
                emit TokensEarned(users[i], amounts[i], reason, block.timestamp);
            }
        }
    }
    
    /**
     * @dev Get boost statistics for a fan-creator pair
     * @param fan Address of the fan
     * @param creator Address of the creator
     * @return Number of boosts given
     */
    function getBoostCount(address fan, address creator) external view returns (uint256) {
        return fanBoosts[fan][creator];
    }
    
    /**
     * @dev Get total boosts received by a creator
     * @param creator Address of the creator
     * @return Total number of boosts
     */
    function getTotalBoosts(address creator) external view returns (uint256) {
        return totalBoostsReceived[creator];
    }
    
    /**
     * @dev Check if a creator has claimed their airdrop
     * @param creator Address of the creator
     * @return True if claimed
     */
    function hasClaimedCreatorAirdrop(address creator) external view returns (bool) {
        return hasClaimedAirdrop[creator];
    }
    
    /**
     * @dev Calculate cost to boost influence N times
     * @param boostCount Number of boosts
     * @return Total token cost
     */
    function calculateBoostCost(uint256 boostCount) external pure returns (uint256) {
        return BOOST_COST * boostCount;
    }
    
    /**
     * @dev Calculate points awarded for N boosts
     * @param boostCount Number of boosts
     * @return Total influence points
     */
    function calculateBoostPoints(uint256 boostCount) external pure returns (uint256) {
        return BOOST_POINTS * boostCount;
    }
}
