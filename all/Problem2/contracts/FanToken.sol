// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev ERC20 token for fan engagement and creator support
 */
contract FanToken is ERC20, Ownable {
    // Token economics
    uint256 public constant INITIAL_SUPPLY = 1000000 * 10**18; // 1 million tokens
    uint256 public constant TOKENS_PER_ETH = 1000; // Exchange rate
    
    // Spending tracking
    mapping(address => uint256) public tokensSpent;
    
    // Events
    event TokensPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event TokensSpent(address indexed spender, uint256 amount, string purpose);
    
    constructor() ERC20("FanToken", "FAN") Ownable(msg.sender) {
        _mint(address(this), INITIAL_SUPPLY);
    }
    
    /**
     * @dev Purchase fan tokens with ETH
     */
    function purchaseTokens() external payable {
        require(msg.value > 0, "Must send ETH to purchase tokens");
        
        uint256 tokenAmount = msg.value * TOKENS_PER_ETH;
        require(balanceOf(address(this)) >= tokenAmount, "Insufficient tokens available");
        
        _transfer(address(this), msg.sender, tokenAmount);
        
        emit TokensPurchased(msg.sender, tokenAmount, msg.value);
    }
    
    /**
     * @dev Spend tokens for a specific purpose (tracked)
     * @param amount Amount of tokens to spend
     * @param purpose Purpose of spending (e.g., "Boost", "NFT Purchase")
     */
    function spendTokens(uint256 amount, string memory purpose) external {
        require(balanceOf(msg.sender) >= amount, "Insufficient token balance");
        require(bytes(purpose).length > 0, "Purpose cannot be empty");
        
        _transfer(msg.sender, address(this), amount);
        tokensSpent[msg.sender] += amount;
        
        emit TokensSpent(msg.sender, amount, purpose);
    }
    
    /**
     * @dev Owner can withdraw collected ETH
     */
    function withdrawETH() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH to withdraw");
        
        (bool success, ) = payable(owner()).call{value: balance}("");
        require(success, "ETH withdrawal failed");
    }
    
    /**
     * @dev Get contract token balance
     */
    function getContractTokenBalance() external view returns (uint256) {
        return balanceOf(address(this));
    }
    
    /**
     * @dev Get contract ETH balance
     */
    function getContractETHBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    /**
     * @dev Calculate token amount for given ETH
     * @param ethAmount Amount of ETH
     */
    function calculateTokenAmount(uint256 ethAmount) external pure returns (uint256) {
        return ethAmount * TOKENS_PER_ETH;
    }
}
