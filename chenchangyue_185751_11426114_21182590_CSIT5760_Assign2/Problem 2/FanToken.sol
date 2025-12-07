// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

contract FanToken is ERC20, Ownable {
    ReputationManager public reputationManager;

    constructor(address _reputationManagerAddress) ERC20("FanToken", "FAN") Ownable(msg.sender) {
        reputationManager = ReputationManager(_reputationManagerAddress);
        _mint(msg.sender, 1000000 * 10 ** decimals()); // Initial supply for testing
    }

    function boostCreator(address creator, uint256 amount) public {
        require(balanceOf(msg.sender) >= amount, "Insufficient balance");
        _burn(msg.sender, amount);

        // Boost influence (1 token = 1 point)
        reputationManager.updateScore(creator, amount);
    }
}