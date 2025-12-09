// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface IInfluencerNFT {
    function updateScore(address creator, uint256 points) external;
    function hasProfile(address creator) external view returns (bool);
}

/**
 * @title FanToken
 * @dev ERC-20 token with staking mechanism to boost creator influence scores
 * 
 * CORE FEATURES:
 * - Standard ERC-20 token (transferable)
 * - Stake tokens to support creators
 * - Automatic influence score updates
 * - Multi-creator staking support
 * - Anti-self-staking protection
 * 
 * STAKING MECHANISM:
 * - 1000 tokens staked = 1 influence point per day
 * - Points calculated based on time staked
 * - Unstaking returns tokens but removes boost
 * 
 * EXAMPLE:
 * - Alice stakes 10,000 FAN for Creator Bob
 * - After 1 day: Bob gets 10 influence points
 * - After 7 days: Bob gets 70 influence points
 * - Alice unstakes: tokens returned, no more daily boost
 */
contract FanToken is ERC20, Ownable, ReentrancyGuard {
    
    // ============================================
    // STATE VARIABLES
    // ============================================
    
    /// @dev Reference to InfluencerNFT contract
    IInfluencerNFT public immutable influencerNFT;
    
    /// @dev Conversion rate: 1000 tokens staked = 1 point per day
    uint256 public constant TOKENS_PER_POINT_PER_DAY = 1000 * 10**18;
    
    /// @dev Minimum stake amount (anti-spam)
    uint256 public constant MIN_STAKE = 100 * 10**18;  // 100 tokens
    
    // ============================================
    // STRUCTS
    // ============================================
    
    /**
     * @dev Stake information for a user-creator pair
     * @param amount Number of tokens staked
     * @param startTime Timestamp when stake began
     * @param lastClaimTime Last time points were claimed
     */
    struct Stake {
        uint256 amount;           // Tokens staked
        uint256 startTime;        // When stake started
        uint256 lastClaimTime;    // Last point claim time
    }
    
    // ============================================
    // STORAGE MAPPINGS
    // ============================================
    
    /// @dev User => Creator => Stake details
    mapping(address => mapping(address => Stake)) public stakes;
    
    /// @dev Creator => Total tokens staked for them
    mapping(address => uint256) public totalStakedForCreator;
    
    /// @dev User => Total tokens they have staked across all creators
    mapping(address => uint256) public totalStakedByUser;
    
    // ============================================
    // EVENTS
    // ============================================
    
    /**
     * @dev Emitted when tokens are staked
     */
    event Staked(
        address indexed user,
        address indexed creator,
        uint256 amount,
        uint256 timestamp
    );
    
    /**
     * @dev Emitted when tokens are unstaked
     */
    event Unstaked(
        address indexed user,
        address indexed creator,
        uint256 amount,
        uint256 pointsEarned,
        uint256 timestamp
    );
    
    /**
     * @dev Emitted when influence points are claimed
     */
    event PointsClaimed(
        address indexed user,
        address indexed creator,
        uint256 points,
        uint256 timestamp
    );
    
    // ============================================
    // ERRORS
    // ============================================
    
    error CreatorNotRegistered();
    error SelfStakingNotAllowed();
    error InsufficientStakeAmount();
    error NoStakeFound();
    error InsufficientBalance();
    error TransferFailed();
    
    // ============================================
    // MODIFIERS
    // ============================================
    
    modifier creatorExists(address creator) {
        if (!influencerNFT.hasProfile(creator)) revert CreatorNotRegistered();
        _;
    }
    
    modifier cannotStakeSelf(address creator) {
        if (msg.sender == creator) revert SelfStakingNotAllowed();
        _;
    }
    
    // ============================================
    // CONSTRUCTOR
    // ============================================
    
    /**
     * @dev Initialize FanToken
     * @param _nftContract Address of InfluencerNFT contract
     * @param _initialSupply Initial token supply (18 decimals)
     */
    constructor(
        address _nftContract,
        uint256 _initialSupply
    ) ERC20("FanToken", "FAN") Ownable(msg.sender) {
        require(_nftContract != address(0), "Invalid NFT contract");
        influencerNFT = IInfluencerNFT(_nftContract);
        
        // Mint initial supply to deployer
        _mint(msg.sender, _initialSupply);
    }
    
    // ============================================
    // STAKING FUNCTIONS
    // ============================================
    
    /**
     * @dev Stake tokens to support a creator
     * @param creator Address of the creator to support
     * @param amount Number of tokens to stake (must be >= MIN_STAKE)
     * 
     * Requirements:
     * - Creator must have a profile
     * - Cannot stake for yourself
     * - Amount must be >= MIN_STAKE (100 tokens)
     * - User must have sufficient token balance
     * 
     * Effects:
     * - Transfers tokens from user to contract
     * - Records stake with current timestamp
     * - Updates total stake counters
     * 
     * Emits: {Staked}
     */
    function stake(address creator, uint256 amount) 
        external 
        nonReentrant
        creatorExists(creator)
        cannotStakeSelf(creator)
    {
        if (amount < MIN_STAKE) revert InsufficientStakeAmount();
        if (balanceOf(msg.sender) < amount) revert InsufficientBalance();
        
        // Claim any pending points before modifying stake
        if (stakes[msg.sender][creator].amount > 0) {
            _claimPoints(msg.sender, creator);
        }
        
        // Transfer tokens to contract
        _transfer(msg.sender, address(this), amount);
        
        // Update stake information
        Stake storage userStake = stakes[msg.sender][creator];
        
        if (userStake.amount == 0) {
            // New stake
            userStake.startTime = block.timestamp;
        }
        
        userStake.amount += amount;
        userStake.lastClaimTime = block.timestamp;
        
        // Update totals
        totalStakedForCreator[creator] += amount;
        totalStakedByUser[msg.sender] += amount;
        
        emit Staked(msg.sender, creator, amount, block.timestamp);
    }
    
    /**
     * @dev Unstake tokens and claim earned points
     * @param creator Address of the creator
     * @param amount Number of tokens to unstake (0 = unstake all)
     * 
     * Requirements:
     * - User must have an active stake
     * - Amount must not exceed staked amount
     * 
     * Effects:
     * - Claims all pending influence points
     * - Returns tokens to user
     * - Updates stake records
     * 
     * Emits: {Unstaked}, {PointsClaimed}
     */
    function unstake(address creator, uint256 amount) 
        external 
        nonReentrant
    {
        Stake storage userStake = stakes[msg.sender][creator];
        if (userStake.amount == 0) revert NoStakeFound();
        
        // If amount is 0, unstake everything
        uint256 unstakeAmount = amount == 0 ? userStake.amount : amount;
        
        require(unstakeAmount <= userStake.amount, "Insufficient staked amount");
        
        // Claim pending points before unstaking
        uint256 pointsEarned = _claimPoints(msg.sender, creator);
        
        // Update stake
        userStake.amount -= unstakeAmount;
        
        // Update totals
        totalStakedForCreator[creator] -= unstakeAmount;
        totalStakedByUser[msg.sender] -= unstakeAmount;
        
        // If fully unstaked, reset timestamps
        if (userStake.amount == 0) {
            userStake.startTime = 0;
            userStake.lastClaimTime = 0;
        }
        
        // Return tokens to user
        _transfer(address(this), msg.sender, unstakeAmount);
        
        emit Unstaked(msg.sender, creator, unstakeAmount, pointsEarned, block.timestamp);
    }
    
    /**
     * @dev Claim accumulated influence points without unstaking
     * @param creator Address of the creator
     * 
     * Requirements:
     * - User must have an active stake
     * 
     * Returns:
     * - Number of points claimed
     * 
     * Emits: {PointsClaimed}
     */
    function claimPoints(address creator) external nonReentrant returns (uint256) {
        if (stakes[msg.sender][creator].amount == 0) revert NoStakeFound();
        
        uint256 points = _claimPoints(msg.sender, creator);
        
        emit PointsClaimed(msg.sender, creator, points, block.timestamp);
        
        return points;
    }
    
    // ============================================
    // INTERNAL FUNCTIONS
    // ============================================
    
    /**
     * @dev Internal function to calculate and award points
     * @param user Address of the staker
     * @param creator Address of the creator
     * @return points Number of points awarded
     */
    function _claimPoints(address user, address creator) 
        internal 
        returns (uint256 points) 
    {
        Stake storage userStake = stakes[user][creator];
        
        if (userStake.amount == 0) return 0;
        
        // Calculate time elapsed since last claim
        uint256 timeElapsed = block.timestamp - userStake.lastClaimTime;
        
        if (timeElapsed == 0) return 0;
        
        // Calculate points: (amount * days elapsed) / TOKENS_PER_POINT_PER_DAY
        points = (userStake.amount * timeElapsed) / (TOKENS_PER_POINT_PER_DAY * 1 days);
        
        if (points > 0) {
            // Update last claim time
            userStake.lastClaimTime = block.timestamp;
            
            // Award points to creator
            influencerNFT.updateScore(creator, points);
        }
    }
    
    // ============================================
    // VIEW FUNCTIONS
    // ============================================
    
    /**
     * @dev Calculate pending points for a stake
     * @param user Address of the staker
     * @param creator Address of the creator
     * @return Pending influence points
     */
    function getPendingPoints(address user, address creator) 
        external 
        view 
        returns (uint256) 
    {
        Stake memory userStake = stakes[user][creator];
        
        if (userStake.amount == 0) return 0;
        
        uint256 timeElapsed = block.timestamp - userStake.lastClaimTime;
        
        return (userStake.amount * timeElapsed) / (TOKENS_PER_POINT_PER_DAY * 1 days);
    }
    
    /**
     * @dev Get stake information
     * @param user Address of the staker
     * @param creator Address of the creator
     * @return amount Tokens staked
     * @return startTime When stake began
     * @return lastClaimTime Last claim timestamp
     * @return pendingPoints Points ready to claim
     */
    function getStakeInfo(address user, address creator) 
        external 
        view 
        returns (
            uint256 amount,
            uint256 startTime,
            uint256 lastClaimTime,
            uint256 pendingPoints
        )
    {
        Stake memory userStake = stakes[user][creator];
        
        uint256 timeElapsed = block.timestamp - userStake.lastClaimTime;
        pendingPoints = userStake.amount > 0 
            ? (userStake.amount * timeElapsed) / (TOKENS_PER_POINT_PER_DAY * 1 days)
            : 0;
        
        return (
            userStake.amount,
            userStake.startTime,
            userStake.lastClaimTime,
            pendingPoints
        );
    }
    
    /**
     * @dev Get all stakes for a user (helper for UI)
     * @param user Address of the staker
     * @param creators Array of creator addresses to check
     * @return amounts Array of staked amounts
     */
    function getUserStakes(address user, address[] calldata creators) 
        external 
        view 
        returns (uint256[] memory amounts) 
    {
        amounts = new uint256[](creators.length);
        
        for (uint256 i = 0; i < creators.length; i++) {
            amounts[i] = stakes[user][creators[i]].amount;
        }
    }
    
    /**
     * @dev Calculate daily point rate for a stake
     * @param stakedAmount Number of tokens staked
     * @return Points per day
     */
    function getDailyPointRate(uint256 stakedAmount) 
        external 
        pure 
        returns (uint256) 
    {
        return stakedAmount / TOKENS_PER_POINT_PER_DAY;
    }
    
    // ============================================
    // ADMIN FUNCTIONS
    // ============================================
    
    /**
     * @dev Mint new tokens (owner only)
     * @param to Recipient address
     * @param amount Number of tokens to mint
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
    
    /**
     * @dev Burn tokens from owner's balance
     * @param amount Number of tokens to burn
     */
    function burn(uint256 amount) external onlyOwner {
        _burn(msg.sender, amount);
    }
}
