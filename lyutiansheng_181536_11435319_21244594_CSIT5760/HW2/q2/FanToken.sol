// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev Fan Token ERC20 Implementation
 */
contract FanToken is ERC20, Ownable {
    // Reputation manager contract address
    address public reputationManager;

    // Events
    event TokensMinted(address indexed to, uint256 amount);
    event ReputationManagerUpdated(address newManager);

    modifier onlyReputationManager() {
        require(msg.sender == reputationManager, "Only ReputationManager can call");
        _;
    }

    constructor() ERC20("FanToken", "FAN") {
        _mint(msg.sender, 1000000 * 10**decimals()); // Initial supply: 1 million tokens
    }

    /**
     * @dev Set the reputation manager contract address
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        reputationManager = _reputationManager;
        emit ReputationManagerUpdated(_reputationManager);
    }

    /**
     * @dev Mint new tokens (only callable by reputation manager)
     */
    function mint(address to, uint256 amount) external onlyReputationManager {
        _mint(to, amount);
        emit TokensMinted(to, amount);
    }

    /**
     * @dev Airdrop tokens to creator fans
     */
    function airdrop(address[] memory recipients, uint256 amount) external onlyOwner {
        for (uint256 i = 0; i < recipients.length; i++) {
            _mint(recipients[i], amount);
        }
    }

    /**
     * @dev Batch transfer tokens to multiple recipients
     */
    function batchTransfer(address[] memory recipients, uint256[] memory amounts) external {
        require(recipients.length == amounts.length, "Arrays length mismatch");
        
        for (uint256 i = 0; i < recipients.length; i++) {
            transfer(recipients[i], amounts[i]);
        }
    }
}