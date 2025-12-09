// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, ERC20Burnable, Ownable {
    
    address public reputationManager;
    uint256 public boostCostPerPoint;
    uint256 public constant MAX_SUPPLY = 1_000_000_000 * 10**18;
    uint256 public constant INITIAL_SUPPLY = 100_000_000 * 10**18;
    
    event TokensUsedForBoost(
        address indexed fan,
        address indexed creator,
        uint256 tokensSpent,
        uint256 pointsBoosted
    );
    
    event CreatorAirdrop(
        address indexed creator,
        address[] recipients,
        uint256 amountPerRecipient
    );
    
    event ReputationManagerUpdated(address indexed oldManager, address indexed newManager);
    event BoostCostUpdated(uint256 oldCost, uint256 newCost);
    
    error InvalidAddress();
    error ExceedsMaxSupply();
    error InsufficientBalance();
    error OnlyReputationManager();
    error InvalidAmount();
    
    constructor(
        address initialOwner,
        uint256 _boostCostPerPoint
    ) ERC20("Fan Token", "FAN") Ownable(initialOwner) {
        if (initialOwner == address(0)) revert InvalidAddress();
        if (_boostCostPerPoint == 0) revert InvalidAmount();
        
        boostCostPerPoint = _boostCostPerPoint;
        _mint(initialOwner, INITIAL_SUPPLY);
    }
    
    function setReputationManager(address _reputationManager) external onlyOwner {
        if (_reputationManager == address(0)) revert InvalidAddress();
        
        address oldManager = reputationManager;
        reputationManager = _reputationManager;
        
        emit ReputationManagerUpdated(oldManager, _reputationManager);
    }
    
    function setBoostCost(uint256 _newCost) external onlyOwner {
        if (_newCost == 0) revert InvalidAmount();
        
        uint256 oldCost = boostCostPerPoint;
        boostCostPerPoint = _newCost;
        
        emit BoostCostUpdated(oldCost, _newCost);
    }
    
    function mint(address to, uint256 amount) external onlyOwner {
        if (to == address(0)) revert InvalidAddress();
        if (totalSupply() + amount > MAX_SUPPLY) revert ExceedsMaxSupply();
        
        _mint(to, amount);
    }
    
    function burnForBoost(
        address fan,
        address creator,
        uint256 points
    ) external returns (uint256 tokensSpent) {
        if (msg.sender != reputationManager) revert OnlyReputationManager();
        if (points == 0) revert InvalidAmount();
        
        tokensSpent = points * boostCostPerPoint;
        
        if (balanceOf(fan) < tokensSpent) revert InsufficientBalance();
        
        _burn(fan, tokensSpent);
        
        emit TokensUsedForBoost(fan, creator, tokensSpent, points);
        
        return tokensSpent;
    }
    
    function airdropToFans(
        address[] calldata recipients,
        uint256 amountPerRecipient
    ) external {
        if (recipients.length == 0) revert InvalidAmount();
        if (amountPerRecipient == 0) revert InvalidAmount();
        
        uint256 totalAmount = recipients.length * amountPerRecipient;
        if (balanceOf(msg.sender) < totalAmount) revert InsufficientBalance();
        
        for (uint256 i = 0; i < recipients.length; i++) {
            if (recipients[i] != address(0)) {
                _transfer(msg.sender, recipients[i], amountPerRecipient);
            }
        }
        
        emit CreatorAirdrop(msg.sender, recipients, amountPerRecipient);
    }
    
    function calculateBoostCost(uint256 points) external view returns (uint256 cost) {
        return points * boostCostPerPoint;
    }
    
    function remainingMintableSupply() external view returns (uint256 remaining) {
        return MAX_SUPPLY - totalSupply();
    }
}
