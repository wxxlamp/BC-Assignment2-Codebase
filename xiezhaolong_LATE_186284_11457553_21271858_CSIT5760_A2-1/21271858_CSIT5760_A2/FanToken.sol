// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

contract FanToken is ERC20, Ownable {
    ReputationManager public reputationManager;
    uint256 public constant BOOST_COST = 10 * 10**18; // 10 tokens per boost
    
    event ScoreBoosted(address indexed creator, address fan, uint256 tokensSpent);

    constructor(address _reputationManager) ERC20("FanToken", "FAN") Ownable(msg.sender) {
        reputationManager = ReputationManager(_reputationManager);
        
        // Mint initial supply to contract owner
        _mint(msg.sender, 1000000 * 10**18);
    }

    function boostCreatorScore(address creator) external {
        require(balanceOf(msg.sender) >= BOOST_COST, "Insufficient FanTokens");
        
        // Burn tokens
        _burn(msg.sender, BOOST_COST);
        
        // Add points to creator (5 points per boost)
        // In practice, this would call reputationManager.updateScore()
        emit ScoreBoosted(creator, msg.sender, BOOST_COST);
        
        // Simulate point addition
        // reputationManager.updateScore(creator, 5);
    }

    function mintTokens(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}