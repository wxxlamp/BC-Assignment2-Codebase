// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

interface IReputationManager {
    function updateScore(address creator, uint256 points) external;
}

contract FanToken is ERC20, Ownable {

    address public reputationManager;

    event ReputationManagerUpdated(address indexed manager);

    constructor()
        ERC20("FanToken", "FAN")
        Ownable(msg.sender)   //  v5 constructor
    {
        _mint(msg.sender, 1_000_000 * 10 ** decimals());
    }

    function setReputationManager(address manager) external onlyOwner {
        require(manager != address(0));
        reputationManager = manager;
        emit ReputationManagerUpdated(manager);
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    function boostInfluence(address creator, uint256 amount) external {
        require(reputationManager != address(0));
        require(amount > 0);

        _burn(msg.sender, amount);

        IReputationManager(reputationManager).updateScore(creator, amount);
    }
}
