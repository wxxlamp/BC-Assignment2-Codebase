// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title IInfluencerNFT
 * @dev Interface to interact with InfluencerNFT contract
 */
interface IInfluencerNFT {
    function isInfluencerActive(uint256 tokenId) external view returns (bool);
    function getTotalInfluencers() external view returns (uint256);
    function ownerOf(uint256 tokenId) external view returns (address);
}

/**
 * @title IReputationManager
 * @dev Interface to interact with ReputationManager contract
 */
interface IReputationManager {
    function simulateSocialInteraction(uint256 tokenId, uint256 engagementBoost) external;
}

/**
 * @title FanToken
 * @dev ERC-20 token that fans spend to boost creator influence or claim NFT airdrops
 * Optional feature worth +5 bonus points
 */
contract FanToken is ERC20, Ownable {

    IInfluencerNFT public influencerNFT;
    IReputationManager public reputationManager;

    // Token economics
    uint256 public constant INITIAL_SUPPLY = 1000000 * 10**18; // 1 million tokens
    uint256 public constant BOOST_COST = 10 * 10**18; // 10 tokens per boost
    uint256 public constant ENGAGEMENT_BOOST_AMOUNT = 5; // +5 engagement points per boost
    uint256 public constant AIRDROP_AMOUNT = 100 * 10**18; // 100 tokens per airdrop claim

    // Tracking airdrop claims
    mapping(uint256 => bool) public hasClaimedAirdrop;
    
    // Tracking boosts per influencer
    mapping(uint256 => uint256) public totalBoostsReceived;

    // Events
    event InfluencerBoosted(
        address indexed fan,
        uint256 indexed tokenId,
        uint256 tokenAmount,
        uint256 engagementBoost,
        uint256 timestamp
    );
    event AirdropClaimed(
        address indexed influencer,
        uint256 indexed tokenId,
        uint256 amount,
        uint256 timestamp
    );
    event TokensBurned(
        address indexed user,
        uint256 amount,
        uint256 timestamp
    );

    constructor(address _influencerNFT, address _reputationManager) 
        ERC20("FanToken", "FAN") 
        Ownable(msg.sender) 
    {
        require(_influencerNFT != address(0), "Invalid NFT contract");
        require(_reputationManager != address(0), "Invalid ReputationManager");
        
        influencerNFT = IInfluencerNFT(_influencerNFT);
        reputationManager = IReputationManager(_reputationManager);
        
        // Mint initial supply to owner for distribution
        _mint(msg.sender, INITIAL_SUPPLY);
    }

    /**
     * @dev Update contract addresses (only owner)
     */
    function setContracts(address _influencerNFT, address _reputationManager) external onlyOwner {
        if (_influencerNFT != address(0)) {
            influencerNFT = IInfluencerNFT(_influencerNFT);
        }
        if (_reputationManager != address(0)) {
            reputationManager = IReputationManager(_reputationManager);
        }
    }

    /**
     * @dev Fans spend tokens to boost an influencer's engagement score
     * @param _tokenId Token ID of influencer to boost
     */
    function boostInfluencer(uint256 _tokenId) external {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(influencerNFT.isInfluencerActive(_tokenId), "Influencer not active");
        require(balanceOf(msg.sender) >= BOOST_COST, "Insufficient tokens");

        // Burn tokens from fan
        _burn(msg.sender, BOOST_COST);

        // Boost engagement score via ReputationManager
        reputationManager.simulateSocialInteraction(_tokenId, ENGAGEMENT_BOOST_AMOUNT);

        // Track boost
        totalBoostsReceived[_tokenId]++;

        emit InfluencerBoosted(
            msg.sender, 
            _tokenId, 
            BOOST_COST, 
            ENGAGEMENT_BOOST_AMOUNT, 
            block.timestamp
        );
        emit TokensBurned(msg.sender, BOOST_COST, block.timestamp);
    }

    /**
     * @dev Influencers claim initial airdrop (one-time per NFT)
     * @param _tokenId Token ID to claim airdrop for
     */
    function claimAirdrop(uint256 _tokenId) external {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(influencerNFT.ownerOf(_tokenId) == msg.sender, "Not NFT owner");
        require(influencerNFT.isInfluencerActive(_tokenId), "Influencer not active");
        require(!hasClaimedAirdrop[_tokenId], "Airdrop already claimed");

        // Mark as claimed
        hasClaimedAirdrop[_tokenId] = true;

        // Mint tokens to influencer
        _mint(msg.sender, AIRDROP_AMOUNT);

        emit AirdropClaimed(msg.sender, _tokenId, AIRDROP_AMOUNT, block.timestamp);
    }

    /**
     * @dev Owner distributes tokens to fans for engagement (promotional)
     * @param _recipients Array of fan addresses
     * @param _amounts Array of token amounts
     */
    function distributeFanRewards(
        address[] calldata _recipients, 
        uint256[] calldata _amounts
    ) external onlyOwner {
        require(_recipients.length == _amounts.length, "Array length mismatch");
        
        for (uint256 i = 0; i < _recipients.length; i++) {
            require(_recipients[i] != address(0), "Invalid recipient");
            _mint(_recipients[i], _amounts[i]);
        }
    }

    /**
     * @dev Get boost statistics for an influencer
     */
    function getBoostStats(uint256 _tokenId) external view returns (
        uint256 boostCount,
        uint256 totalTokensSpent,
        uint256 totalEngagementGained
    ) {
        boostCount = totalBoostsReceived[_tokenId];
        totalTokensSpent = boostCount * BOOST_COST;
        totalEngagementGained = boostCount * ENGAGEMENT_BOOST_AMOUNT;
        
        return (boostCount, totalTokensSpent, totalEngagementGained);
    }

    /**
     * @dev Check if an influencer has claimed airdrop
     */
    function hasInfluencerClaimedAirdrop(uint256 _tokenId) external view returns (bool) {
        return hasClaimedAirdrop[_tokenId];
    }

    /**
     * @dev Burn tokens (anyone can burn their own tokens)
     */
    function burn(uint256 _amount) external {
        _burn(msg.sender, _amount);
        emit TokensBurned(msg.sender, _amount, block.timestamp);
    }
}
