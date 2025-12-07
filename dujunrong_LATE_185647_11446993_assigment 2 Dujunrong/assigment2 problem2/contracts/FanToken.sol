// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @author Du Jun Rong
 * @dev ERC-20 token that fans can use to boost creator influence scores
 * or participate in creator NFT airdrops and engagement activities.
 */
contract FanToken is ERC20, Ownable {
    
    /// @dev Mapping to track authorized spenders (e.g., ReputationManager)
    mapping(address => bool) public authorizedSpenders;
    
    /// @notice Event emitted when tokens are spent to boost influence
    event TokensSpentForBoost(address indexed fan, address indexed creator, uint256 amount);
    
    /// @notice Event emitted when an address is authorized/deauthorized
    event SpenderAuthorizationChanged(address indexed spender, bool authorized);
    
    /**
     * @dev Constructor that mints initial supply to deployer
     * @param initialSupply The initial token supply (in whole tokens, will be multiplied by 10^18)
     */
    constructor(uint256 initialSupply) ERC20("FanToken", "FAN") Ownable(msg.sender) {
        _mint(msg.sender, initialSupply * 10 ** decimals());
    }
    
    /**
     * @notice Authorize or deauthorize an address to spend tokens on behalf of users
     * @param spender The address to authorize/deauthorize
     * @param authorized True to authorize, false to deauthorize
     */
    function setAuthorizedSpender(address spender, bool authorized) external onlyOwner {
        authorizedSpenders[spender] = authorized;
        emit SpenderAuthorizationChanged(spender, authorized);
    }
    
    /**
     * @notice Mint new tokens (only owner can mint)
     * @param to Address to receive tokens
     * @param amount Amount of tokens to mint
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
    
    /**
     * @notice Burn tokens from caller's balance
     * @param amount Amount of tokens to burn
     */
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
    
    /**
     * @notice Spend tokens to boost a creator's influence (called by authorized contracts)
     * @param fan The fan spending tokens
     * @param creator The creator being boosted
     * @param amount Amount of tokens to spend
     */
    function spendForBoost(address fan, address creator, uint256 amount) external {
        require(authorizedSpenders[msg.sender], "FanToken: caller not authorized");
        require(balanceOf(fan) >= amount, "FanToken: insufficient balance");
        
        _burn(fan, amount);
        emit TokensSpentForBoost(fan, creator, amount);
    }
}
