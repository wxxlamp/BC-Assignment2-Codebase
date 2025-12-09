// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev ERC-20 token for fan engagement and influence boosting
 */
contract FanToken is ERC20, Ownable {
    // Reputation manager contract
    address public reputationManager;
    
    // Airdrop tracking
    mapping(address => bool) public airdropClaimed;
    
    // Events
    event AirdropClaimed(address indexed user, uint256 amount);
    event ReputationManagerUpdated(address indexed manager);
    
    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Caller is not reputation manager");
        _;
    }
    
    constructor() ERC20("FanToken", "FAN") Ownable(msg.sender) {
        // Initial supply: 1,000,000 tokens
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }
    
    /**
     * @dev Set reputation manager contract
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
        emit ReputationManagerUpdated(_reputationManager);
    }
    
    /**
     * @dev Claim airdrop for fans (one-time)
     */
    function claimAirdrop() external {
        require(!airdropClaimed[msg.sender], "Airdrop already claimed");
        require(reputationManager != address(0), "Reputation manager not set");
        
        airdropClaimed[msg.sender] = true;
        uint256 airdropAmount = 100 * 10 ** decimals(); // 100 tokens
        
        _mint(msg.sender, airdropAmount);
        emit AirdropClaimed(msg.sender, airdropAmount);
    }
    
    /**
     * @dev Mint tokens for specific actions (only reputation manager)
     */
    function mintForEngagement(address _to, uint256 _amount) external onlyReputationManager {
        _mint(_to, _amount);
    }
    
    /**
     * @dev Burn tokens (only reputation manager)
     */
    function burnForBoost(address _from, uint256 _amount) external onlyReputationManager {
        _burn(_from, _amount);
    }
}