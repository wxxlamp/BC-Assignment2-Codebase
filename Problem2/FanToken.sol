// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    address public influencerNFTContract;
    uint256 public constant TOKEN_PRICE = 1; // 1 wei = 1 token
    
    constructor(uint256 initialSupply) ERC20("Fan Token", "FAN") Ownable(msg.sender) {
        _mint(address(this), initialSupply); // Mint to contract address instead of owner
    }
    
    function setInfluencerNFTContract(address _contract) external onlyOwner {
        influencerNFTContract = _contract;
    }
    
    // Purchase tokens function
    function purchaseTokens() external payable {
        require(msg.value > 0, "Must send ETH to purchase tokens");
        
        uint256 tokenAmount = msg.value;
        require(balanceOf(address(this)) >= tokenAmount, "Insufficient tokens available");
        
        // Transfer tokens from contract to purchaser
        _transfer(address(this), msg.sender, tokenAmount);
        
        // Transfer ETH to owner
        payable(owner()).transfer(msg.value);
    }
    
    // Owner can withdraw tokens from contract
    function withdrawTokens(uint256 amount) external onlyOwner {
        _transfer(address(this), owner(), amount);
    }
    
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
    
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
    
    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) public virtual override returns (bool) {
        address spender = _msgSender();
        
        // Check: if recipient is InfluencerNFT contract, transfer directly without approval
        if (to == influencerNFTContract) {
            _transfer(from, to, amount);
            return true;
        }
        
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }
}